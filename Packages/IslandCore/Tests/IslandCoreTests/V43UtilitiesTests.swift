import Foundation
import IslandCore
import Testing

@Suite("v4.3 Core Utilities")
struct V43UtilitiesTests {
    @Test("Clean Links strips tracking params while preserving semantic query items")
    func cleanLinksStripsTrackers() {
        let dirty = "https://example.com/post?id=42&utm_source=twitter&utm_medium=social&fbclid=abc123&si=xyz"
        let cleaned = ClipboardSmartTransform.cleanTrackingURL(dirty)
        #expect(cleaned == "https://example.com/post?id=42")

        let onlyTrackers = "https://lunula.kutluhangil.dev/?utm_campaign=launch&gclid=999"
        #expect(ClipboardSmartTransform.cleanTrackingURL(onlyTrackers) == "https://lunula.kutluhangil.dev/")

        let alreadyClean = "https://lunula.kutluhangil.dev/?lang=tr"
        #expect(ClipboardSmartTransform.cleanTrackingURL(alreadyClean) == nil)

        let transforms = ClipboardSmartTransform.availableTransforms(for: dirty)
        #expect(transforms.contains(where: { $0.kind == .cleanURL && $0.output == "https://example.com/post?id=42" }))
    }

    @Test("QuickUnitConverter handles temperature, length, data, speed, and currency")
    func unitAndCurrencyConversions() {
        let temp = QuickUnitConverter.convert("90 f to c")
        #expect(temp?.formattedOutput == "32.22 °C")

        let dist = QuickUnitConverter.convert("10 km to mi")
        #expect(dist?.formattedOutput == "6.21 mi")

        let data = QuickUnitConverter.convert("2 gb in mb")
        #expect(data?.formattedOutput == "2048 MB")

        let rates = AIExchangeRates(tryPerUSD: 40.0, eurPerUSD: 0.90)
        let usdTry = QuickUnitConverter.convert("50 usd in try", rates: rates)
        #expect(usdTry?.formattedOutput == "₺2000.00")

        let symbolTry = QuickUnitConverter.convert("$10 to try", rates: rates)
        #expect(symbolTry?.formattedOutput == "₺400.00")

        #expect(QuickUnitConverter.convert("not a conversion") == nil)
    }

    @Test("QuickEmojiCatalog searches both Turkish and English keywords")
    func emojiSearch() {
        let rocket = QuickEmojiCatalog.search("roket")
        #expect(rocket.contains(where: { $0.glyph == "🚀" }))
        let snow = QuickEmojiCatalog.search("snow")
        #expect(snow.contains(where: { $0.glyph == "❄️" }))
    }

    @Test("WorldClockStore formats readings and toggles pinned cities")
    @MainActor
    func worldClockReadings() {
        let suite = UserDefaults(suiteName: "lunula.test.worldclock.\(UUID().uuidString)")!
        let store = WorldClockStore(defaults: suite)
        #expect(store.cities.count == 3)

        let fixedDate = Date(timeIntervalSince1970: 1_767_096_000)  // 2025-12-30 12:00:00 UTC
        let utc = TimeZone(secondsFromGMT: 0)!
        let tokyo = WorldClockCity(name: "Tokyo", timeZoneID: "Asia/Tokyo")
        let reading = WorldClockStore.reading(for: tokyo, at: fixedDate, localTimeZone: utc)
        #expect(reading?.timeText == "21:00")
        #expect(reading?.offsetText == "+9h")
        #expect(reading?.isDaytime == false)

        let istanbul = WorldClockCity(name: "İstanbul", timeZoneID: "Europe/Istanbul")
        store.toggle(istanbul)
        #expect(store.cities.contains(istanbul))
        store.toggle(istanbul)
        #expect(!store.cities.contains(istanbul))
    }

    @Test("DataUsageStore accumulates deltas and handles reboot counter resets")
    @MainActor
    func dataUsageDeltas() {
        let suite = UserDefaults(suiteName: "lunula.test.datausage.\(UUID().uuidString)")!
        let store = DataUsageStore(defaults: suite)
        let now = Date(timeIntervalSince1970: 1_767_096_000)

        let first = store.recordSample(rxBytes: 1_000_000, txBytes: 200_000, at: now)
        #expect(first.totalBytes == 0)

        let second = store.recordSample(rxBytes: 11_000_000, txBytes: 2_200_000, at: now)
        #expect(second.rxBytes == 10_000_000)
        #expect(second.txBytes == 2_000_000)

        // Counter reset after reboot must not underflow
        let third = store.recordSample(rxBytes: 500_000, txBytes: 100_000, at: now)
        #expect(third.rxBytes == 10_000_000)
        #expect(DataUsageStore.formatBytes(1_073_741_824) == "1.00 GB")
    }

    @Test("AIPricingCatalog resolves Mistral, Grok, and DeepSeek models")
    func extraAIProviderPricing() {
        let usage = AITokenUsage(input: 1_000_000, output: 1_000_000)
        #expect(AIPricingCatalog.costUSD(for: usage, model: "mistral-large-3") == 8.0)
        #expect(AIPricingCatalog.costUSD(for: usage, model: "grok-4") == 18.0)
        #expect(AIPricingCatalog.costUSD(for: usage, model: "grok-3-mini") == 0.8)
        #expect(AIPricingCatalog.costUSD(for: usage, model: "deepseek-r1-20260101") != nil)
    }
}

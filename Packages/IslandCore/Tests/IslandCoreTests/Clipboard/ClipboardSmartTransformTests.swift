import Foundation
import Testing

@testable import IslandCore

@Suite struct ClipboardSmartTransformTests {
    @Test func transformsJSONBase64TimestampAndColors() {
        let jsonTransforms = ClipboardSmartTransform.availableTransforms(for: #"{"b":2,"a":1}"#)
        #expect(jsonTransforms.first?.kind == .prettyJSON)
        #expect(jsonTransforms.first?.output.contains("\n") == true)

        let b64Transforms = ClipboardSmartTransform.availableTransforms(for: "SGVsbG8gTHVudWxh")
        #expect(b64Transforms.contains { $0.kind == .decodeBase64 && $0.output == "Hello Lunula" })

        let tsSeconds = ClipboardSmartTransform.availableTransforms(for: "1700000000")
        #expect(tsSeconds.contains { $0.kind == .unixTimestamp && $0.output == "2023-11-14T22:13:20Z" })

        let tsMillis = ClipboardSmartTransform.availableTransforms(for: "1700000000000")
        #expect(tsMillis.contains { $0.kind == .unixTimestamp && $0.output == "2023-11-14T22:13:20Z" })

        let hex = ClipboardSmartTransform.availableTransforms(for: "#FF8000")
        #expect(hex.contains { $0.kind == .hexToRGB && $0.output == "rgb(255, 128, 0)" })

        let rgb = ClipboardSmartTransform.availableTransforms(for: "rgb(255, 128, 0)")
        #expect(rgb.contains { $0.kind == .rgbToHex && $0.output == "#FF8000" })
    }

    @Test func otpDetectorExtractsStandaloneAndKeywordCodesWithoutFalsePositives() {
        #expect(ClipboardOTPDetector.extractCode(from: "482910") == "482910")
        #expect(ClipboardOTPDetector.extractCode(from: "482 910") == "482910")
        #expect(ClipboardOTPDetector.extractCode(from: "482-910") == "482910")
        #expect(ClipboardOTPDetector.formatted("482910") == "482 910")

        #expect(ClipboardOTPDetector.extractCode(from: "Your GitHub verification code is 739104.") == "739104")
        #expect(ClipboardOTPDetector.extractCode(from: "Giriş doğrulama kodunuz: 192837") == "192837")

        #expect(ClipboardOTPDetector.extractCode(from: "Order #123456 shipped today") == nil)
        #expect(ClipboardOTPDetector.extractCode(from: "2026") == nil)
        #expect(ClipboardOTPDetector.extractCode(from: "https://example.com/123456") == nil)
    }

    @Test func diagnosticsReportEncodesSortedSecretFreeJSON() throws {
        let report = DiagnosticsReport(
            appVersion: "0.1.0",
            buildNumber: "1",
            macOSVersion: "27.3",
            displayCount: 2,
            hasHardwareNotch: true,
            visualStyle: "lunula",
            surfaceMaterial: "liquidGlass",
            displayMode: "allDisplays",
            enabledFeatures: ["weather", "nowPlaying"],
            permissions: ["calendar": "granted"]
        )
        let json = report.formattedJSON()
        #expect(json.contains("\"appVersion\" : \"0.1.0\""))
        #expect(json.contains("\"hasHardwareNotch\" : true"))
        let decoded = try JSONDecoder().decode(DiagnosticsReport.self, from: Data(json.utf8))
        #expect(decoded == report)
        #expect(decoded.enabledFeatures == ["nowPlaying", "weather"])
    }

    @Test func splitBatteryFormattingAndAirPodsAlertSubtitle() {
        let formatted = AudioDeviceAlertRules.formatSplitBattery(left: 92, right: 88, caseLevel: 64)
        #expect(formatted == "L 92% · R 88% · Case 64%")
        #expect(AudioDeviceAlertRules.formatSplitBattery(left: nil, right: nil, caseLevel: nil) == nil)

        let airpods = AudioDeviceInfo(
            id: 7, name: "AirPods Pro", transport: .bluetooth, batteryLevel: 88, batteryDetail: formatted)
        let alert = AudioDeviceAlertRules.alert(for: airpods, connectedSubtitle: "Connected")
        if case .text(let title, let subtitle, let symbol) = alert.detail {
            #expect(title == "AirPods Pro")
            #expect(subtitle == "L 92% · R 88% · Case 64%")
            #expect(symbol == "airpodspro")
        } else {
            Issue.record("Expected text detail")
        }
    }
}

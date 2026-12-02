import Foundation
import Testing

@testable import IslandCore

@Suite private struct IslandURLParserTests {
    func parse(_ s: String) -> Result<IslandURLCommand, IslandURLError> { IslandURLParser.parse(URL(string: s)!) }
    @Test func parsesShowActivityWithAllFields() {
        let r = parse(
            "lunula://activity/show?id=build&title=Derleme&subtitle=Lunula&symbol=hammer&accent=FF8000&progress=0.4&duration=600"
        )
        #expect(
            r
                == .success(
                    .showActivity(
                        .init(
                            id: "build", title: "Derleme", subtitle: "Lunula", symbol: "hammer",
                            accent: RGBAColor(hex: "FF8000"), progress: 0.4, duration: 600))))
    }
    @Test func percentDecodesTurkishCharacters() {
        guard
            case .success(.showActivity(let req)) = parse(
                "lunula://activity/show?id=m&title=Toplant%C4%B1%20ba%C5%9Fl%C4%B1yor")
        else {
            Issue.record()
            return
        }
        #expect(req.title == "Toplantı başlıyor")
    }
    @Test func rejectsMissingTitle() {
        #expect(parse("lunula://activity/show?id=a") == .failure(.missingParameter("title")))
    }
    @Test func clampsProgressAndTruncatesTitle() {
        guard
            case .success(.showActivity(let req)) = parse(
                "lunula://activity/show?id=a&title=\(String(repeating: "x", count: 100))&progress=1.7")
        else {
            Issue.record()
            return
        }
        #expect(req.progress == 1 && req.title.count == 80 && req.title.hasSuffix("…"))
    }
    @Test func rejectsDurationOver8Hours() {
        #expect(
            parse("lunula://activity/show?id=a&title=t&duration=40000") == .failure(.invalidParameter("duration")))
    }
    @Test func rejectsInvalidID() {
        #expect(parse("lunula://activity/show?id=a%20b&title=t") == .failure(.invalidParameter("id")))
    }
    @Test func parsesEndTimerAndToggle() {
        #expect(parse("lunula://activity/end?id=a") == .success(.endActivity(id: "a")))
        #expect(parse("lunula://timer/start?minutes=25") == .success(.startTimer(minutes: 25)))
        #expect(parse("lunula://island/toggle") == .success(.toggleIsland))
        #expect(parse("lunula://activity/end?id=a%20b") == .failure(.invalidParameter("id")))
    }
    @Test func rejectsWrongSchemeAndUnknownCommand() {
        #expect(parse("other://activity/show?id=a&title=t") == .failure(.wrongScheme))
        #expect(parse("lunula://foo/bar") == .failure(.unknownCommand("foo/bar")))
    }
    @Test func parsesAIUsageAndAgentApprovals() {
        #expect(
            parse("lunula://ai/usage?provider=Claude%20Code&tokens=42000&cost=1.25&limit=45")
                == .success(
                    .updateAIUsage(
                        provider: "Claude Code", tokensUsed: 42000, costUSD: 1.25, windowLimitPercent: 45)))
        #expect(
            parse("lunula://agent/approval?id=req-1&agent=Claude%20Code&command=git%20push")
                == .success(
                    .requestAgentApproval(id: "req-1", agent: "Claude Code", command: "git push")))
        #expect(
            parse("lunula://agent/resolve?id=req-1")
                == .success(.resolveAgentApproval(id: "req-1")))
    }

    @Test func parsesBrowserMediaUpdateAndClear() {
        let r = parse(
            "lunula://media/update?title=Lofi%20Beats&artist=ChilledCow&album=YouTube&playing=1&duration=180&position=15&artwork=https://i.ytimg.com/vi/abc/hqdefault.jpg"
        )
        #expect(
            r
                == .success(
                    .updateBrowserMedia(
                        BrowserMediaUpdate(
                            title: "Lofi Beats", artist: "ChilledCow", album: "YouTube", isPlaying: true,
                            duration: 180, position: 15,
                            artworkURL: URL(string: "https://i.ytimg.com/vi/abc/hqdefault.jpg")))))

        let httpArt = parse("lunula://media/update?title=Song&playing=0&artwork=http://insecure.example/a.jpg")
        if case .success(.updateBrowserMedia(let update)) = httpArt {
            #expect(update.isPlaying == false && update.artworkURL == nil)
        } else {
            Issue.record("Expected updateBrowserMedia")
        }

        #expect(parse("lunula://media/update?artist=OnlyArtist") == .failure(.missingParameter("title")))
        #expect(parse("lunula://media/clear") == .success(.clearBrowserMedia))
    }

    @Test func parsesBadgeAndSparklineOnCustomActivity() {
        let valid = parse(
            "lunula://activity/show?id=pulse&title=Mac%20mini&badge=12%25&spark=0.1,0.4,0.8,1.5,-0.2")
        guard case .success(.showActivity(let req)) = valid else {
            Issue.record("Expected showActivity with badge and sparkline")
            return
        }
        #expect(req.badge == "12%")
        #expect(req.sparkline == [0.1, 0.4, 0.8, 1.0, 0.0])

        let badSpark = parse("lunula://activity/show?id=pulse&title=Server&spark=abc,def")
        #expect(badSpark == .failure(.invalidParameter("spark")))
    }
}

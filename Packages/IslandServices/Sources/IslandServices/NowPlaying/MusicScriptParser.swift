import Foundation
import IslandCore

enum MusicScriptParser {
    /// `{state, name, artist, album, duration s, position s, persistent ID}`; stopped or a blank name (streams and
    /// radio on Tahoe can return garbage) yields nil: no info beats wrong info.
    static func parse(_ value: ScriptValue, now: Date) -> NowPlayingSnapshot? {
        guard let items = PlayerScripts.texts(value), items.count >= 7, let state = items[0].string,
            state != "stopped", let title = items[1].string, !title.isEmpty, let id = items[6].string
        else { return nil }
        let volume = items.count > 7 ? items[7].double.map { min(max(Int($0.rounded()), 0), 100) } : nil
        return NowPlayingSnapshot(
            source: .music, trackID: id, title: title, artist: items[2].string ?? "", album: items[3].string,
            artworkKey: "music:" + id, duration: items[4].double, position: items[5].double ?? 0,
            positionTimestamp: now, isPlaying: state == "playing", soundVolume: volume)
    }

    static func parseUpNext(_ value: ScriptValue) -> [UpNextTrack] {
        guard let items = PlayerScripts.texts(value) else { return [] }
        var tracks: [UpNextTrack] = []
        for entry in items {
            guard let raw = entry.string else { continue }
            let parts = raw.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
            guard parts.count >= 2 else { continue }
            let id = parts[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let title = parts[1].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !id.isEmpty, !title.isEmpty else { continue }
            let artist = parts.count >= 3 ? parts[2].trimmingCharacters(in: .whitespacesAndNewlines) : ""
            tracks.append(UpNextTrack(id: id, title: title, artist: artist))
        }
        return tracks
    }
}

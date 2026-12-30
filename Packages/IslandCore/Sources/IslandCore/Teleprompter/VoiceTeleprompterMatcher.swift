import Foundation

public struct TeleprompterToken: Equatable, Sendable, Identifiable {
    public var id: Int
    public var raw: String
    public var normalized: String

    public init(id: Int, raw: String, normalized: String) {
        self.id = id
        self.raw = raw
        self.normalized = normalized
    }
}

/// Pure-Foundation voice-tracking word aligner for the notch teleprompter (Linux-testable, zero polling).
/// Aligns live speech recognition transcripts against script tokens using a forward-biased sliding window
/// so repeated phrases later in a talk never cause erratic jumps.
public enum VoiceTeleprompterMatcher {
    public static func normalizeWord(_ word: String) -> String {
        let folded = word.folding(
            options: [.caseInsensitive, .diacriticInsensitive], locale: Locale(identifier: "en_US_POSIX")
        )
        .lowercased()
        let filtered = folded.unicodeScalars.filter { CharacterSet.alphanumerics.contains($0) }
        return String(String.UnicodeScalarView(filtered))
    }

    public static func tokenize(_ script: String) -> [TeleprompterToken] {
        let rawWords = script.split(whereSeparator: \.isWhitespace).map(String.init)
        var out: [TeleprompterToken] = []
        out.reserveCapacity(rawWords.count)
        for (idx, word) in rawWords.enumerated() {
            out.append(TeleprompterToken(id: idx, raw: word, normalized: normalizeWord(word)))
        }
        return out
    }

    /// Computes the updated active script word index given the latest cumulative speech transcript.
    public static func matchWordIndex(
        tokens: [TeleprompterToken],
        transcript: String,
        currentIndex: Int
    ) -> Int {
        guard !tokens.isEmpty else { return 0 }
        let clampedCurrent = min(max(currentIndex, 0), tokens.count - 1)
        let spokenWords =
            transcript
            .split(whereSeparator: \.isWhitespace)
            .map { normalizeWord(String($0)) }
            .filter { !$0.isEmpty }
        guard !spokenWords.isEmpty else { return clampedCurrent }

        let tail = Array(spokenWords.suffix(4))
        let searchStart = max(0, clampedCurrent - 2)
        let searchEnd = min(tokens.count - 1, clampedCurrent + 24)
        guard searchStart <= searchEnd else { return clampedCurrent }

        var bestIndex = clampedCurrent
        var bestScore = 0

        for candidateEnd in searchStart...searchEnd {
            var score = 0
            // Compare backwards from `tail.last` against `tokens[candidateEnd]`, `tokens[candidateEnd - 1]`, ...
            for offset in 0..<tail.count {
                let tokenPos = candidateEnd - offset
                let tailPos = tail.count - 1 - offset
                guard tokenPos >= 0 else { break }
                let scriptWord = tokens[tokenPos].normalized
                let spokenWord = tail[tailPos]
                guard !scriptWord.isEmpty, !spokenWord.isEmpty else { continue }
                if scriptWord == spokenWord {
                    score += (offset == 0 ? 4 : 3)
                } else if scriptWord.count >= 4, spokenWord.count >= 4,
                    scriptWord.prefix(4) == spokenWord.prefix(4)
                {
                    // Handles Turkish/inflected suffixes (e.g. "çentik" vs "çentikte").
                    score += 2
                }
            }
            // Slight preference for smooth forward progression on ties.
            if score > bestScore
                || (score == bestScore && score >= 4 && candidateEnd >= clampedCurrent
                    && candidateEnd <= clampedCurrent + 4)
            {
                bestScore = score
                bestIndex = candidateEnd
            }
        }

        // Require at least one solid word match (score >= 4) or two prefix matches before moving the cursor.
        return bestScore >= 4 ? bestIndex : clampedCurrent
    }

    public static func progress(wordIndex: Int, totalCount: Int) -> Double {
        guard totalCount > 1 else { return totalCount == 1 ? 1.0 : 0.0 }
        let clamped = min(max(wordIndex, 0), totalCount - 1)
        return Double(clamped) / Double(totalCount - 1)
    }
}

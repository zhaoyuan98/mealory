import Foundation

extension String {
    /// A grouping key that treats "Tonkotsu Ramen", "tonkotsu  ramen" and "TONKOTSU
    /// RAMEN" as one food.
    ///
    /// This is what stands in for a `Food` entity: group by this key instead of
    /// maintaining canonical rows and a dedupe UI. See docs/plan-phase-1-3.md §4.2.
    var normalizedKey: String {
        let folded = folding(
            options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive],
            locale: nil
        )
        let words = folded.split(whereSeparator: { $0.isWhitespace || $0.isNewline })
        return words.joined(separator: " ")
    }
}

extension Array where Element == String {
    /// Tags joined into a delimited string so a store-level `contains("|ramen|")`
    /// predicate works — SwiftData cannot reliably predicate over a stored array.
    var tagsKey: String {
        let keys = map { $0.normalizedKey }.filter { !$0.isEmpty }
        if keys.isEmpty {
            return ""
        }
        return "|" + keys.joined(separator: "|") + "|"
    }

    /// De-duplicates tags by normalised key while preserving the user's own casing
    /// and the order they were entered in.
    var deduplicatedTags: [String] {
        var seenKeys: Set<String> = []
        var result: [String] = []
        for tag in self {
            let trimmed = tag.trimmingCharacters(in: .whitespacesAndNewlines)
            let key = trimmed.normalizedKey
            if key.isEmpty {
                continue
            }
            if seenKeys.contains(key) {
                continue
            }
            seenKeys.insert(key)
            result.append(trimmed)
        }
        return result
    }
}

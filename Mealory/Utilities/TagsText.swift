import Foundation

/// Tags are edited as one comma-separated field rather than a chip editor — fewer
/// taps, and nothing to build. The conversion is pure so it can be tested directly.
enum TagsText {
    static func tags(fromUserInput input: String) -> [String] {
        let parts = input.split(separator: ",", omittingEmptySubsequences: true)
        let trimmed = parts.map { part in
            return part.trimmingCharacters(in: .whitespacesAndNewlines)
        }
        return trimmed.deduplicatedTags
    }

    static func userInput(fromTags tags: [String]) -> String {
        return tags.joined(separator: ", ")
    }
}

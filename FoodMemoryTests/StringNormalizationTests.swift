import Testing
@testable import FoodMemory

struct StringNormalizationTests {
    @Test(arguments: [
        ("Tonkotsu Ramen", "tonkotsu ramen"),
        ("TONKOTSU RAMEN", "tonkotsu ramen"),
        ("  tonkotsu   ramen  ", "tonkotsu ramen"),
        ("Tonkotsu\tRamen", "tonkotsu ramen"),
    ])
    func groupsEquivalentNamesUnderOneKey(input: String, expected: String) {
        #expect(input.normalizedKey == expected)
    }

    @Test func foldsDiacritics() {
        #expect("Crème Brûlée".normalizedKey == "creme brulee")
        #expect("Crème Brûlée".normalizedKey == "creme brulee".normalizedKey)
    }

    @Test func foldsFullWidthCharacters() {
        #expect("ＲＡＭＥＮ".normalizedKey == "ramen")
    }

    @Test func emptyAndWhitespaceOnlyCollapseToEmpty() {
        #expect("".normalizedKey == "")
        #expect("   ".normalizedKey == "")
    }

    /// CJK has no case or width to fold, so it must pass through unchanged.
    @Test func leavesCJKIntact() {
        #expect("豚骨ラーメン".normalizedKey == "豚骨ラーメン")
    }
}

struct TagsKeyTests {
    @Test func wrapsAndDelimitsSoContainsMatchesWholeTags() {
        let key = ["Ramen", "Rich Broth"].tagsKey
        #expect(key == "|ramen|rich broth|")
        #expect(key.contains("|ramen|"))
        // The delimiters are what stop "ram" matching "ramen".
        #expect(!key.contains("|ram|"))
    }

    @Test func emptyTagListProducesEmptyKey() {
        let tags: [String] = []
        #expect(tags.tagsKey == "")
    }

    @Test func skipsBlankTags() {
        #expect(["ramen", "", "   "].tagsKey == "|ramen|")
    }

    @Test func deduplicationKeepsFirstSpellingAndOrder() {
        let deduplicated = ["Ramen", "ramen", "Spicy", "  RAMEN  "].deduplicatedTags
        #expect(deduplicated == ["Ramen", "Spicy"])
    }

    @Test func deduplicationTrimsAndDropsBlanks() {
        #expect(["  spicy  ", ""].deduplicatedTags == ["spicy"])
    }
}

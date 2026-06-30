// Ported from https://github.com/junegunn/fzf/blob/v0.61.0/src/algo/algo.go
// License: MIT License

@testable import SwiftFzfAlgorithm
import Testing

struct AlgoTests {

    func assertMatch(caseSensitive: Bool, input: String, pattern: String, sidx: Int, eidx: Int, score: Int) {
        assertMatch2(caseSensitive: caseSensitive, normalize: false, input: input, pattern: pattern, sidx: sidx, eidx: eidx, score: score)
    }

    func assertMatch2(caseSensitive: Bool, normalize: Bool, input: String, pattern: String, sidx: Int, eidx: Int, score: Int) {
        let patternToUse = caseSensitive ? pattern : pattern.lowercased()

        let (res, pos) = fuzzyMatchV1(caseSensitive: caseSensitive, normalize: normalize, text: input, pattern: patternToUse, withPos: true)

        var start: Int
        var end: Int

        if pos == nil || pos!.isEmpty {
            start = res.start
            end = res.end
        } else {
            let sortedPos = pos!.sorted()
            start = sortedPos[0]
            end = sortedPos[sortedPos.count - 1] + 1
        }

        #expect(start == sidx)
        #expect(end == eidx)
        #expect(res.score == score)
    }

    @Test func fuzzyMatch() {
        assertMatch(caseSensitive: false, input: "fooBarbaz1", pattern: "oBZ",
                    sidx: 2, eidx: 9, score: scoreMatch * 3 + bonusCamel123 + scoreGapStart + scoreGapExtension * 3)

        assertMatch(caseSensitive: false, input: "foo bar baz", pattern: "fbb", sidx: 0, eidx: 9,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryWhite * 2 + 2 * scoreGapStart + 4 * scoreGapExtension)

        assertMatch(caseSensitive: false, input: "fooBarbaz1", pattern: "oBZ", sidx: 2, eidx: 9,
                    score: scoreMatch * 3 + bonusCamel123 + scoreGapStart + scoreGapExtension * 3)
        assertMatch(caseSensitive: false, input: "foo bar baz", pattern: "fbb", sidx: 0, eidx: 9,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryWhite * 2 + 2 * scoreGapStart + 4 * scoreGapExtension)
        assertMatch(caseSensitive: false, input: "/AutomatorDocument.icns", pattern: "rdoc", sidx: 9, eidx: 13,
                    score: scoreMatch * 4 + bonusCamel123 + bonusConsecutive * 2)
        assertMatch(caseSensitive: false, input: "/man1/zshcompctl.1", pattern: "zshc", sidx: 6, eidx: 10,
                    score: scoreMatch * 4 + bonusBoundaryDelimiter * bonusFirstCharMultiplier + bonusBoundaryDelimiter * 3)
        assertMatch(caseSensitive: false, input: "/.oh-my-zsh/cache", pattern: "zshc", sidx: 8, eidx: 13,
                    score: scoreMatch * 4 + bonusBoundary * bonusFirstCharMultiplier + bonusBoundary * 2 + scoreGapStart + bonusBoundaryDelimiter)
        assertMatch(caseSensitive: false, input: "ab0123 456", pattern: "12356", sidx: 3, eidx: 10,
                    score: scoreMatch * 5 + bonusConsecutive * 3 + scoreGapStart + scoreGapExtension)
        assertMatch(caseSensitive: false, input: "abc123 456", pattern: "12356", sidx: 3, eidx: 10,
                    score: scoreMatch * 5 + bonusCamel123 * bonusFirstCharMultiplier + bonusCamel123 * 2 + bonusConsecutive + scoreGapStart + scoreGapExtension)
        assertMatch(caseSensitive: false, input: "foo/bar/baz", pattern: "fbb", sidx: 0, eidx: 9,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryDelimiter * 2 + 2 * scoreGapStart + 4 * scoreGapExtension)
        assertMatch(caseSensitive: false, input: "fooBarBaz", pattern: "fbb", sidx: 0, eidx: 7,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusCamel123 * 2 + 2 * scoreGapStart + 2 * scoreGapExtension)
        assertMatch(caseSensitive: false, input: "foo barbaz", pattern: "fbb", sidx: 0, eidx: 8,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryWhite + scoreGapStart * 2 + scoreGapExtension * 3)
        assertMatch(caseSensitive: false, input: "fooBar Baz", pattern: "foob", sidx: 0, eidx: 4,
                    score: scoreMatch * 4 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryWhite * 3)
        assertMatch(caseSensitive: false, input: "xFoo-Bar Baz", pattern: "foo-b", sidx: 1, eidx: 6,
                    score: scoreMatch * 5 + bonusCamel123 * bonusFirstCharMultiplier + bonusCamel123 * 2 + bonusNonWord + bonusBoundary)

        assertMatch(caseSensitive: true, input: "fooBarbaz", pattern: "oBz", sidx: 2, eidx: 9,
                    score: scoreMatch * 3 + bonusCamel123 + scoreGapStart + scoreGapExtension * 3)
        assertMatch(caseSensitive: true, input: "Foo/Bar/Baz", pattern: "FBB", sidx: 0, eidx: 9,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryDelimiter * 2 + scoreGapStart * 2 + scoreGapExtension * 4)
        assertMatch(caseSensitive: true, input: "FooBarBaz", pattern: "FBB", sidx: 0, eidx: 7,
                    score: scoreMatch * 3 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusCamel123 * 2 + scoreGapStart * 2 + scoreGapExtension * 2)
        assertMatch(caseSensitive: true, input: "FooBar Baz", pattern: "FooB", sidx: 0, eidx: 4,
                    score: scoreMatch * 4 + bonusBoundaryWhite * bonusFirstCharMultiplier + bonusBoundaryWhite * 2 + max(bonusCamel123, bonusBoundaryWhite))

        // Consecutive bonus updated
        assertMatch(caseSensitive: true, input: "foo-bar", pattern: "o-ba", sidx: 2, eidx: 6,
                    score: scoreMatch * 4 + bonusBoundary * 3)

        // Non-match
        assertMatch(caseSensitive: true, input: "fooBarbaz", pattern: "oBZ", sidx: -1, eidx: -1, score: 0)
        assertMatch(caseSensitive: true, input: "Foo Bar Baz", pattern: "fbb", sidx: -1, eidx: -1, score: 0)
        assertMatch(caseSensitive: true, input: "fooBarbaz", pattern: "fooBarbazz", sidx: -1, eidx: -1, score: 0)
    }

}

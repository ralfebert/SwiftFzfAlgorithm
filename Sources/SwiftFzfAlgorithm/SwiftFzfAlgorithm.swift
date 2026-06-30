// Ported from https://github.com/junegunn/fzf/blob/v0.61.0/src/algo/algo.go
// License: MIT License

// MARK: - Scoring Constants

let scoreMatch = 16
let scoreGapStart = -3
let scoreGapExtension = -1

let bonusBoundary = scoreMatch / 2
let bonusNonWord = scoreMatch / 2
let bonusCamel123 = bonusBoundary + scoreGapExtension
let bonusConsecutive = -(scoreGapStart + scoreGapExtension)
let bonusFirstCharMultiplier = 2

let bonusBoundaryWhite = bonusBoundary + 2
let bonusBoundaryDelimiter = bonusBoundary + 1
let delimiterChars = "/,:;|"

// MARK: - Result

public struct Result {
    public var start: Int
    public var end: Int
    public var score: Int
}

func normalizeRune(_ character: Character) -> Character {
    character
}

public func fuzzyMatchV1(caseSensitive: Bool, normalize: Bool, text: String, pattern: String, withPos: Bool) -> (Result, [Int]?) {

    if pattern.isEmpty {
        return (Result(start: 0, end: 0, score: 0), nil)
    }

    let patternRunes = Array(pattern)

    var pidx = 0
    var sidx = -1
    var eidx = -1

    let lenRunes = text.count
    let lenPattern = patternRunes.count

    for index in 0 ..< lenRunes {
        let actualIndex = index
        var char = text[text.index(text.startIndex, offsetBy: actualIndex)]

        if !caseSensitive {
            #warning("check the case where it returns multiple characters")
            char = char.lowercased().first!
        }

        if normalize {
            char = normalizeRune(char)
        }

        let pchar = patternRunes[pidx]
        if char == pchar {
            if sidx < 0 {
                sidx = index
            }
            pidx += 1
            if pidx == lenPattern {
                eidx = index + 1
                break
            }
        }
    }

    if sidx >= 0 && eidx >= 0 {
        pidx -= 1
        for index in stride(from: eidx - 1, through: sidx, by: -1) {
            let tidx = index
            var char = text[text.index(text.startIndex, offsetBy: tidx)]

            if !caseSensitive {
                #warning("check the case where it returns multiple characters")
                char = char.lowercased().first!
            }

            if normalize {
                char = normalizeRune(char)
            }

            let pidx_ = pidx
            let pchar = patternRunes[pidx_]

            if char == pchar {
                pidx -= 1
                if pidx < 0 {
                    sidx = index
                    break
                }
            }
        }

        let (score, pos) = calculateScore(caseSensitive: caseSensitive, normalize: normalize, text: text, pattern: pattern, sidx: sidx, eidx: eidx, withPos: withPos)
        return (Result(start: sidx, end: eidx, score: score), pos)
    }

    return (Result(start: -1, end: -1, score: 0), nil)
}

enum CharClass: Int {
    case white = 0
    case nonWord
    case delimiter
    case lower
    case upper
    case letter
    case number
}

let initialCharClass = CharClass.white

func charClassOf(_ char: Character) -> CharClass {
    if char.isLowercase {
        return .lower
    } else if char.isUppercase {
        return .upper
    } else if char.isNumber {
        return .number
    } else if char.isLetter {
        return .letter
    } else if char.isWhitespace {
        return .white
    } else if delimiterChars.contains(char) {
        return .delimiter
    }
    return .nonWord
}

func bonusFor(prevClass: CharClass, cl: CharClass) -> Int {
    if cl.rawValue > CharClass.nonWord.rawValue {
        switch prevClass {
        case .white:
            // Word boundary after whitespace
            return bonusBoundaryWhite
        case .delimiter:
            // Word boundary after a delimiter character
            return bonusBoundaryDelimiter
        case .nonWord:
            // Word boundary
            return bonusBoundary
        default:
            break
        }
    }

    if prevClass == .lower && cl == .upper ||
        prevClass != .number && cl == .number
    {
        // camelCase letter123
        return bonusCamel123
    }

    switch cl {
    case .nonWord, .delimiter:
        return bonusNonWord
    case .white:
        return bonusBoundaryWhite
    default:
        return 0
    }
}

func calculateScore(caseSensitive: Bool, normalize: Bool, text: String, pattern: String, sidx: Int, eidx: Int, withPos: Bool) -> (score: Int, pos: [Int]) {
    var pidx = 0, score = 0, inGap = false, consecutive = 0, firstBonus = 0
    var pos = [Int]()
    let patternRunes = Array(pattern)

    var prevClass = initialCharClass
    if sidx > 0 {
        prevClass = charClassOf(text[text.index(text.startIndex, offsetBy: sidx - 1)])
    }

    for idx in sidx ..< eidx {
        var char = text[text.index(text.startIndex, offsetBy: idx)]
        let cl = charClassOf(char)

        if !caseSensitive {
            #warning("check the case where it returns multiple characters")
            char = char.lowercased().first!
        }

        var normalizedChar = char

        if normalize {
            normalizedChar = normalizeRune(normalizedChar)
        }

        if normalizedChar == patternRunes[pidx] {
            if withPos {
                pos.append(idx)
            }

            score += scoreMatch
            var bonus = bonusFor(prevClass: prevClass, cl: cl)

            if consecutive == 0 {
                firstBonus = bonus
            } else {
                if bonus >= bonusBoundary && bonus > firstBonus {
                    firstBonus = bonus
                }
                bonus = max(max(bonus, firstBonus), bonusConsecutive)
            }

            if pidx == 0 {
                score += Int(bonus * bonusFirstCharMultiplier)
            } else {
                score += Int(bonus)
            }

            inGap = false
            consecutive += 1
            pidx += 1
        } else {
            if inGap {
                score += scoreGapExtension
            } else {
                score += scoreGapStart
            }

            inGap = true
            consecutive = 0
            firstBonus = 0
        }

        prevClass = cl
    }

    return (score, pos)
}

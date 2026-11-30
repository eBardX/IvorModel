// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct HarpPedalsFootTests {
}

// MARK: -

extension HarpPedalsFootTests {
    private typealias Foot = HarpPedals.Foot

    @Test
    func areAdjacent_acrossFeet() {
        #expect(!Foot.areAdjacent(.b, .e))
        #expect(!Foot.areAdjacent(.e, .b))
        #expect(!Foot.areAdjacent(.d, .a))
    }

    @Test
    func areAdjacent_left() {
        #expect(Foot.areAdjacent(.d, .c))
        #expect(Foot.areAdjacent(.c, .d))
        #expect(Foot.areAdjacent(.c, .b))
        #expect(!Foot.areAdjacent(.d, .b))
    }

    @Test
    func areAdjacent_right() {
        #expect(Foot.areAdjacent(.e, .f))
        #expect(Foot.areAdjacent(.f, .g))
        #expect(Foot.areAdjacent(.g, .a))
        #expect(Foot.areAdjacent(.a, .g))
        #expect(!Foot.areAdjacent(.e, .g))
        #expect(!Foot.areAdjacent(.e, .a))
        #expect(!Foot.areAdjacent(.f, .a))
    }

    @Test
    func areAdjacent_sameLetter() {
        for letter in Pitch.Letter.allCases {
            #expect(!Foot.areAdjacent(letter, letter))
        }
    }

    @Test
    func foot_forLetter() {
        for letter in [Pitch.Letter.d, .c, .b] {
            #expect(Foot.foot(for: letter) == .left)
        }

        for letter in [Pitch.Letter.e, .f, .g, .a] {
            #expect(Foot.foot(for: letter) == .right)
        }
    }

    @Test
    func letters() {
        #expect(Foot.left.letters == [.d, .c, .b])
        #expect(Foot.right.letters == [.e, .f, .g, .a])
    }

    @Test
    func letters_matchFoot() {
        for foot in Foot.allCases {
            for letter in foot.letters {
                #expect(Foot.foot(for: letter) == foot)
            }
        }
    }
}

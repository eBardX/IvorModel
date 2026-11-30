// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTuning
import Testing

struct HarpPedalsChangesTests {
}

// MARK: -

extension HarpPedalsChangesTests {
    private typealias Changes = HarpPedals.Changes

    @Test
    func description_diagramOrder() {
        let changes = Changes([.g: .flat, .c: .natural, .f: .sharp])

        #expect(changes.description == "C♮ F♯ G♭")
    }

    @Test
    func description_empty() {
        #expect(Changes().description.isEmpty)
    }

    @Test
    func isEmpty_andCount() {
        #expect(Changes().isEmpty)
        #expect(Changes().count == 0)       // swiftlint:disable:this empty_count
        #expect(!Changes([.f: .sharp]).isEmpty)
        #expect(Changes([.f: .sharp, .b: .flat]).count == 2)
    }

    @Test
    func letters_diagramOrder() {
        let changes = Changes([.a: .flat, .b: .flat, .e: .flat, .d: .sharp])

        #expect(changes.letters == [.d, .b, .e, .a])
    }

    @Test
    func letters_onFoot() {
        let changes = Changes([.a: .flat, .b: .flat, .e: .flat, .d: .sharp])

        #expect(changes.letters(on: .left) == [.d, .b])
        #expect(changes.letters(on: .right) == [.e, .a])
        #expect(Changes([.f: .sharp]).letters(on: .left).isEmpty)
    }

    @Test
    func parsing_asciiSigns() throws {
        let changes = try Changes(parsing: "Bb F# C")

        #expect(changes == Changes([.b: .flat, .f: .sharp, .c: .natural]))
    }

    @Test
    func parsing_commasAndWhitespace() throws {
        let changes = try Changes(parsing: " d♭,e\tF♯ ,, g ")

        #expect(changes == Changes([.d: .flat, .e: .natural, .f: .sharp, .g: .natural]))
    }

    @Test
    func parsing_conflictingPositions() {
        #expect(throws: HarpPedals.ParseError.conflictingPositions(.d)) {
            try Changes(parsing: "D♭ E D♯")
        }
    }

    @Test
    func parsing_empty() {
        #expect(throws: HarpPedals.ParseError.empty) {
            try Changes(parsing: "")
        }

        #expect(throws: HarpPedals.ParseError.empty) {
            try Changes(parsing: " , \n ")
        }
    }

    @Test
    func parsing_letterAloneIsNatural() throws {
        #expect(try Changes(parsing: "A") == Changes([.a: .natural]))
        #expect(try Changes(parsing: "b") == Changes([.b: .natural]))
    }

    @Test
    func parsing_lowercaseB() throws {
        #expect(try Changes(parsing: "bb") == Changes([.b: .flat]))
        #expect(try Changes(parsing: "eb") == Changes([.e: .flat]))
        #expect(try Changes(parsing: "b#") == Changes([.b: .sharp]))
    }

    @Test
    func parsing_repeatedSamePosition() throws {
        #expect(try Changes(parsing: "F♯ F♯") == Changes([.f: .sharp]))
        #expect(try Changes(parsing: "F♯ f#") == Changes([.f: .sharp]))
    }

    @Test
    func parsing_unicodeSigns() throws {
        let changes = try Changes(parsing: "E♭ C♮ G♯")

        #expect(changes == Changes([.e: .flat, .c: .natural, .g: .sharp]))
    }

    @Test
    func parsing_unknownToken() {
        for token in ["H", "F♯♯", "C𝄪", "Dbb", "#", "F-sharp", "4"] {
            #expect(throws: HarpPedals.ParseError.unknownToken(token)) {
                try Changes(parsing: "C \(token)")
            }
        }
    }

    @Test
    func subscript_letter() {
        let changes = Changes([.f: .sharp])

        #expect(changes[letter: .f] == .sharp)
        #expect(changes[letter: .g] == nil)
    }
}

// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// swiftlint:disable file_length

struct NoteTableStandardTests {
}

// MARK: -

extension NoteTableStandardTests {
    private typealias NoteTableSB = NoteTable<ScoreTime, Pitch>
    private typealias Ornamentation = ScoreNotes.Ornamentation

    @Test
    func augment_factorOfOne_changesNothing() throws {
        var table = NoteTableSB()

        table.insert(attack: 1, duration: 1, pitch: .c4)

        let original = table

        try table.augment(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_invalidAnchorThrows() {
        var table = NoteTableSB()

        table.insert(attack: 2, duration: 1, pitch: .c4)

        #expect(throws: NoteTableSB.Error.invalidAnchor) {
            try table.augment(by: Number(2), anchor: 3)
        }
    }

    @Test
    func augment_invalidFactor() {
        var table = NoteTableSB()

        #expect(throws: NoteTableSB.Error.self) {
            try table.augment(by: Number(0))
        }
    }

    @Test
    func augment_nilAnchorWithNoteIDsUsesSelectedRange() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let noteID2 = table.insert(attack: 4, duration: 1, pitch: .d4)

        try table.augment(by: Number(2), noteIDs: [noteID2])

        var duration4: NoteTableSB.DurationType?

        for note in table where note.noteID == noteID2 {
            duration4 = note.duration
        }

        //
        // Anchored to the selected note's own attack (4), not the whole table's low bound (0), so
        // its attack stays put while its duration still scales:
        //
        #expect(duration4 == 2)

        var attack4: ScoreTime?

        for note in table where note.noteID == noteID2 {
            attack4 = note.attack
        }

        #expect(attack4 == 4)
    }

    @Test
    func augment_noteIDsRestrictsAffectedNotes() throws {
        var table = NoteTableSB()

        let noteID1 = table.insert(attack: 0, duration: 1, pitch: .c4)

        table.insert(attack: 4, duration: 1, pitch: .d4)

        try table.augment(by: Number(2), noteIDs: [noteID1])

        var attacks: [ScoreTime] = []

        for note in table {
            attacks.append(note.attack)
        }

        #expect(attacks.sorted() == [0, 4])
    }

    @Test
    func augment_scalesTimings() throws {
        var table = NoteTableSB()

        table.insert(attack: 1, duration: 1, pitch: .c4)

        try table.augment(by: Number(2))

        #expect(table.timeRange?.upperBound == 3)
    }

    @Test
    func augment_scalesWrittenLengths() throws {
        var table = try c4Table(transformableOrnamentation())

        try table.augment(by: 2, anchor: 0)

        let ornamentation = try #require(table.first?.ornamentation)

        #expect(ornamentation.graceBefore?.events.first?.length == positiveDur(1, 8))
        #expect(ornamentation.fermata?.execution?.hold == .added(positiveDur(1, 2)))
        //
        // Shares are unchanged:
        //
        #expect(ornamentation.graceAfter?.execution?.fromMain == .share(proportion(1, 4)))
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = NoteTable<WallTime, Pitch>()
        let lastTime = WallTime(UInt.max / 4)

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .d4)
        table.insert(attack: lastTime, duration: 1, pitch: .e4)

        let original = table

        #expect(throws: NoteTable<WallTime, Pitch>.Error.augmentFailure(lastTime, 1, .e4, .e4)) {
            try table.augment(by: 8)
        }

        #expect(Array(table) == Array(original))
        #expect(table.pitchRange == original.pitchRange)
        #expect(table.timeRange == original.timeRange)
    }

    @Test
    func augment_validAnchorDoesNotThrow() throws {
        var table = NoteTableSB()

        table.insert(attack: 2, duration: 1, pitch: .c4)

        try table.augment(by: Number(2), anchor: 2)

        #expect(table.timeRange?.lowerBound == 2)
    }

    @Test
    func augmentAndDiminish_someNotes_keepTheTableSorted() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let noteID2 = table.insert(attack: 1, duration: 1, pitch: .d4)

        table.insert(attack: 2, duration: 1, pitch: .e4)

        try table.augment(by: 3, anchor: 0, noteIDs: [noteID2])

        #expect(table.map(\.attack) == [0, 2, 3])

        try table.diminish(by: 3, anchor: 0, noteIDs: [noteID2])

        #expect(table.map(\.attack) == [0, 1, 2])
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        var table = NoteTableSB()

        table.insert(attack: 1, duration: 1, pitch: .c4)

        let original = table

        try table.diminish(by: 1)

        #expect(Array(table) == Array(original))
    }

    @Test
    func diminish_invalidFactor() {
        var table = NoteTableSB()

        #expect(throws: NoteTableSB.Error.self) {
            try table.diminish(by: Number(0))
        }
    }

    @Test
    func diminish_scalesTimings() throws {
        var table = NoteTableSB()

        table.insert(attack: 2, duration: 2, pitch: .c4)

        try table.diminish(by: Number(2))

        #expect(table.timeRange?.upperBound == 3)
    }

    @Test
    func diminish_scalesWrittenLengths() throws {
        var table = try c4Table(transformableOrnamentation())

        try table.diminish(by: 2, anchor: 0)

        let ornamentation = try #require(table.first?.ornamentation)

        #expect(ornamentation.graceBefore?.events.first?.length == positiveDur(1, 32))
        #expect(ornamentation.fermata?.execution?.hold == .added(positiveDur(1, 8)))
    }

    @Test
    func invert_aGracePitchThatCantBeMappedFailsTheNote() throws {
        var table = try keyboardGraceTable(grace: 0)

        table.insert(attack: 1, duration: 1, pitch: NoteNumber(uintValue: 72).unsafelyUnwrapped)

        //
        // Around 60…72, note 0 would become 132, past the last note number.
        //
        let middleC = try #require(NoteNumber(uintValue: 60))

        #expect(throws: NoteTable<ScoreTime, NoteNumber>.Error.invertFailure(0, 1, middleC, middleC)) {
            try table.invert()
        }
    }

    @Test
    func invert_aroundWiderRange_updatesPitchRange() throws {
        //
        // Inverted around C4...G4, wider than the table's own C4...E4, the notes move up to end
        // at G4, and the table's pitch range must follow them.
        //
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        try table.invert(around: Pitch.c4...Pitch.g4)

        let pitches = table.map(\.startPitch)

        #expect(table.pitchRange?.upperBound == .g4)
        #expect(table.pitchRange == pitches.min().flatMap { lo in pitches.max().map { lo...$0 } })
    }

    @Test
    func invert_flipsAMordentsSide() throws {
        var table = ScoreNotes()

        try table.insert(attack: 0,
                         duration: 1,
                         pitch: .c4,
                         ornamentation: Ornamentation(ornament: ornament(.mordent, .step(.above, written: nil))))
        table.insert(attack: 1, duration: 1, pitch: .g4)

        try table.invert()

        let lowerMordent = try ornament(.mordent, .step(.below, written: nil))

        #expect(table.first { $0.attack == 0 }?.ornamentation?.ornament == lowerMordent)
    }

    @Test
    func invert_invalidAnchorThrows() {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        #expect(throws: NoteTableSB.Error.invalidAnchor) {
            try table.invert(around: .d4 ... .e4)
        }
    }

    @Test
    func invert_laterNoteFails_leavesTheTableUnchanged() throws {
        var table = try keyboardGraceTable(grace: 0)

        try table.move(by: later(1))

        table.insert(attack: 0, duration: 1, pitch: 72)

        //
        // Around 60…72, the second note's grace note 0 would become 132, past the last note number.
        //
        let original = table

        #expect(throws: NoteTable<ScoreTime, NoteNumber>.Error.invertFailure(1, 1, 60, 60)) {
            try table.invert()
        }

        #expect(Array(table) == Array(original))
        #expect(table.pitchRange == original.pitchRange)
        #expect(table.timeRange == original.timeRange)
    }

    @Test
    func invert_mapsPitchesAndATrillBecomesAnUnsignedLowerTrill() throws {
        var table = try c4Table(transformableOrnamentation())

        table.insert(attack: 1, duration: 1, pitch: .g4)

        try table.invert()

        //
        // Around C4…G4: C4 becomes G4, D4 becomes F4 (below it), D5 becomes F3 and E4 becomes
        // E♭4.
        //
        let note = try #require(table.first { $0.attack == 0 })
        let ornamentation = try #require(note.ornamentation)

        #expect(note.startPitch == .g4)
        #expect(ornamentation.ornament?.sign == nil)
        #expect(ornamentation.ornament?.partner == .step(.below, written: .f4))
        #expect(ornamentation.graceBefore?.pitches == [.f3])
        #expect(ornamentation.graceAfter?.pitches == ["E♭4"])
    }

    @Test
    func invert_noteIDsRestrictsAffectedNotes() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let noteID2 = table.insert(attack: 1, duration: 1, pitch: .e4)

        try table.invert(noteIDs: [noteID2])

        var pitch1: Pitch?

        for note in table where note.attack == 0 {
            pitch1 = note.startPitch
        }

        //
        // The untouched note's pitch is unaffected:
        //
        #expect(pitch1 == .c4)
    }

    @Test
    func invert_preservesPitchRange() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        let originalRange = table.pitchRange

        try table.invert()

        #expect(table.pitchRange == originalRange)
    }

    @Test
    func invert_validAnchorDoesNotThrow() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)

        let ownRange = try #require(table.pitchRange)

        try table.invert(around: ownRange)

        #expect(table.pitchRange == ownRange)
    }

    @Test
    func move_noteIDsRestrictsAffectedNotes() throws {
        var table = NoteTableSB()

        let noteID1 = table.insert(attack: 0, duration: 1, pitch: .c4)

        table.insert(attack: 4, duration: 1, pitch: .d4)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration, noteIDs: [noteID1])

        var attacks: [ScoreTime] = []

        for note in table {
            attacks.append(note.attack)
        }

        #expect(attacks.sorted() == [2, 4])
    }

    @Test
    func move_passesOrnamentationThrough() throws {
        var table = try c4Table(transformableOrnamentation())

        try table.move(by: later(1))

        #expect(try table.first?.ornamentation == transformableOrnamentation())
    }

    @Test
    func move_shiftsAttackTimes() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let directedDuration = try #require(ScoreTime(0).duration(to: 2))

        try table.move(by: directedDuration)

        #expect(table.timeRange?.lowerBound == 2)
    }

    @Test
    func move_someNotesPastOthers_keepsTheTableSorted() throws {
        var table = NoteTableSB()

        let noteID1 = table.insert(attack: 0, duration: 1, pitch: .c4)

        table.insert(attack: 4, duration: 1, pitch: .d4)

        try table.move(by: later(6), noteIDs: [noteID1])

        #expect(table.map(\.attack) == [4, 6])
    }

    @Test
    func move_timeOverflowThrowsAndLeavesTheTableUnchanged() {
        var table = NoteTable<WallTime, Pitch>()
        let lastTime = WallTime(UInt.max - 100)

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .d4)
        table.insert(attack: lastTime, duration: 1, pitch: .e4)

        let original = table

        #expect(throws: NoteTable<WallTime, Pitch>.Error.moveFailure(lastTime, 1, .e4, .e4)) {
            try table.move(by: DirectedDuration(duration: 1_000, direction: .forward))
        }

        #expect(Array(table) == Array(original))
        #expect(table.pitchRange == original.pitchRange)
        #expect(table.timeRange == original.timeRange)
    }

    @Test
    func reverse_breathMark_movesToChordNowBeforeIt() throws {
        //
        // A breath after C4, before the E4–G4 chord, must, once reversed, follow the chord (now
        // first) instead — on both of its notes.
        //
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4, extras: Extras(elements: [.breathMark]))
        table.insert(attack: 1, duration: 1, pitch: .e4)
        table.insert(attack: 1, duration: 1, pitch: .g4)

        try table.reverse()

        #expect(breathMarkPitches(table) == [.e4, .g4])
    }

    @Test
    func reverse_breathMark_movesToNoteNowBeforeIt() throws {
        //
        // A breath between C4 and E4 must, once reversed, still fall between them: after E4,
        // which now comes before C4.
        //
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4, extras: Extras(elements: [.breathMark, .accent]))
        table.insert(attack: 1, duration: 1, pitch: .e4)
        table.insert(attack: 2, duration: 1, pitch: .g4)

        try table.reverse()

        var accentPitches: [Pitch] = []

        for note in table where note.extras?.contains(.accent) ?? false {
            accentPitches.append(note.startPitch)
        }

        #expect(breathMarkPitches(table) == [.e4])
        #expect(accentPitches == [.c4])
    }

    @Test
    func reverse_breathMark_withNoReversedNoteBefore_staysOnItsNote() throws {
        //
        // G4 is last, so once reversed it's first; nothing selected comes before it, even though
        // the unselected C4 does.
        //
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)
        table.insert(attack: 2, duration: 1, pitch: .g4, extras: Extras(elements: [.breathMark]))

        let noteIDs = Set(table.filter { $0.startPitch != .c4 }.map(\.noteID))

        try table.reverse(noteIDs: noteIDs)

        #expect(breathMarkPitches(table) == [.g4])
    }

    @Test
    func reverse_invalidAnchorThrows() {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 2, duration: 1, pitch: .d4)

        #expect(throws: NoteTableSB.Error.invalidAnchor) {
            try table.reverse(within: ScoreTime(1)...3)
        }
    }

    @Test
    func reverse_keepsVelocitiesOnTheirNote() throws {
        var table = NoteTableSB()

        table.insert(attack: 0,
                     duration: 1,
                     pitch: .c4,
                     extras: Extras(elements: [Extra(name: Extra.attackVelocity.name, values: [.int(100)]),
                                               Extra(name: Extra.releaseVelocity.name, values: [.int(30)])]))
        table.insert(attack: 1, duration: 1, pitch: .e4)

        try table.reverse()

        let c4 = try #require(table.first { $0.startPitch == .c4 })

        #expect(c4.attack == 1)
        #expect(extraValues(.attackVelocity, in: c4.extras) == [.int(100)])
        #expect(extraValues(.releaseVelocity, in: c4.extras) == [.int(30)])
    }

    @Test
    func reverse_mirrorsEachNoteBySpan() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 3, pitch: .e4)

        try table.reverse()

        var spans: [(pitch: Pitch, attack: ScoreTime, release: ScoreTime)] = []

        for note in table {
            spans.append((note.startPitch, note.attack, note.release))
        }

        //
        // Within 0...4, C4 (0–1) lands at 3–4 and E4 (1–4) at 0–3: each note is mirrored by
        // its release, not its attack, so durations are kept and no notes overlap.
        //
        #expect(spans.count == 2)
        #expect(spans.first { $0.pitch == .e4 }.map { [$0.attack, $0.release] } == [0, 3])
        #expect(spans.first { $0.pitch == .c4 }.map { [$0.attack, $0.release] } == [3, 4])
    }

    @Test
    func reverse_noteIDsSelectionIsSelfContained() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let phraseID1 = table.insert(attack: 10, duration: 1, pitch: .d4)
        let phraseID2 = table.insert(attack: 12, duration: 1, pitch: .e4)

        table.insert(attack: 20, duration: 1, pitch: .f4)

        try table.reverse(noteIDs: [phraseID1, phraseID2])

        var phraseAttacks: [ScoreTime] = []

        for note in table where note.noteID == phraseID1 || note.noteID == phraseID2 {
            phraseAttacks.append(note.attack)
        }

        //
        // Mirrored around its own bounds (10...13), not the whole table's (0...21), so the phrase
        // lands back within its own span (10...13) rather than somewhere else entirely:
        //
        #expect(phraseAttacks.sorted() == [10, 12])

        //
        // The notes outside the selection are untouched:
        //
        #expect(table.timeRange == ScoreTime(0)...21)
    }

    @Test
    func reverse_swapsGlidePitches() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, startPitch: .c4, endPitch: .e4)

        let originalTimeRange = table.timeRange

        try table.reverse()

        var swapped = false

        for note in table {
            swapped = (note.startPitch == .e4 && note.endPitch == .c4)
        }

        #expect(table.timeRange == originalTimeRange)
        #expect(swapped)
    }

    @Test
    func reverse_swapsSlurStartAndEnd() throws {
        //
        // A slur from C4 to E4 must, once reversed, run from E4 (now first) to C4.
        //
        var table = NoteTableSB()

        table.insert(attack: 0,
                     duration: 1,
                     startPitch: .c4,
                     endPitch: .c4,
                     extras: Extras(elements: [.slurStart]))
        table.insert(attack: 1,
                     duration: 1,
                     startPitch: .e4,
                     endPitch: .e4,
                     extras: Extras(elements: [.slurEnd]))

        try table.reverse()

        var slurStartPitches: [Pitch] = []
        var slurEndPitches: [Pitch] = []

        for note in table {
            if note.extras?.elements.contains(.slurStart) ?? false {
                slurStartPitches.append(note.startPitch)
            }

            if note.extras?.elements.contains(.slurEnd) ?? false {
                slurEndPitches.append(note.startPitch)
            }
        }

        #expect(slurStartPitches == [.e4])
        #expect(slurEndPitches == [.c4])
    }

    @Test
    func reverse_swapsTheFigures() throws {
        var table = try c4Table(transformableOrnamentation())

        try table.reverse()

        let ornamentation = try #require(table.first?.ornamentation)

        #expect(try ornamentation == (transformableOrnamentation().reversed()))
        #expect(ornamentation.graceAfter?.pitches == [.d5])
        #expect(ornamentation.graceBefore?.pitches == [.e4])
    }

    @Test
    func reverse_validAnchorDoesNotThrow() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 2, duration: 1, pitch: .d4)

        let ownRange = try #require(table.timeRange)

        try table.reverse(within: ownRange)

        #expect(table.timeRange == ownRange)
    }

    @Test
    func reverse_withinWiderRange_updatesTimeRange() throws {
        //
        // Reversed within 0...4, wider than the table's own 0...1, the note lands at 3–4, and the
        // table's time range must follow it.
        //
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        try table.reverse(within: ScoreTime(0)...4)

        #expect(table.timeRange == ScoreTime(3)...4)
    }

    @Test
    func transform_empty_changesNothing() throws {
        var table = NoteTableSB()

        try table.invert(around: Pitch.c4...Pitch.g4)
        try table.reverse(within: ScoreTime(0)...4)
        try table.transpose(by: DirectedInterval(interval: .major2, direction: .ascending))

        #expect(table.isEmpty)
    }

    @Test
    func transform_unknownNoteID_changesNothing() throws {
        var table = NoteTableSB()

        table.insert(attack: 1, duration: 1, pitch: .c4)

        let original = table
        let noteIDs: Set<NoteID> = [NoteID()]

        try table.diminish(by: 2, noteIDs: noteIDs)
        try table.invert(noteIDs: noteIDs)
        try table.reverse(noteIDs: noteIDs)

        #expect(Array(table) == Array(original))
    }

    @Test
    func transpose_aGracePitchThatCantBeMappedFailsTheNote() throws {
        var table = try keyboardGraceTable(grace: 127)
        let middleC = try #require(NoteNumber(uintValue: 60))
        let semitone = try #require(middleC.interval(to: NoteNumber(uintValue: 61).unsafelyUnwrapped))

        #expect(throws: NoteTable<ScoreTime, NoteNumber>.Error.transposeFailure(0, 1, middleC, middleC)) {
            try table.transpose(by: semitone)
        }
    }

    @Test
    func transpose_laterNoteFails_leavesTheTableUnchanged() {
        var table = NoteTable<ScoreTime, NoteNumber>()

        table.insert(attack: 0, duration: 1, pitch: 60)
        table.insert(attack: 1, duration: 1, pitch: 127)

        let original = table

        #expect(throws: NoteTable<ScoreTime, NoteNumber>.Error.transposeFailure(1, 1, 127, 127)) {
            try table.transpose(by: DirectedInterval(interval: 1, direction: .ascending))
        }

        #expect(Array(table) == Array(original))
        #expect(table.pitchRange == original.pitchRange)
        #expect(table.timeRange == original.timeRange)
    }

    @Test
    func transpose_mapsGraceAndPartnerPitches() throws {
        var table = try c4Table(transformableOrnamentation())

        try table.transpose(by: #require(Pitch.c4.interval(to: .d4)))

        let ornamentation = try #require(table.first?.ornamentation)

        #expect(table.first?.startPitch == .d4)
        #expect(ornamentation.graceBefore?.pitches == [.e5])
        #expect(ornamentation.graceAfter?.pitches == ["F♯4"])
        #expect(ornamentation.ornament?.partner == .step(.above, written: .e4))
        #expect(ornamentation.ornament?.sign == .trill)
    }

    @Test
    func transpose_noteIDsRestrictsAffectedNotes() throws {
        var table = NoteTableSB()

        let noteID1 = table.insert(attack: 0, duration: 1, pitch: .c4)

        table.insert(attack: 1, duration: 1, pitch: .d4)

        let interval = try #require(Pitch.c4.interval(to: .e4))

        try table.transpose(by: interval, noteIDs: [noteID1])

        var pitch2: Pitch?

        for note in table where note.attack == 1 {
            pitch2 = note.startPitch
        }

        //
        // The untouched note's pitch is unaffected:
        //
        #expect(pitch2 == .d4)
    }

    @Test
    func transpose_shiftsPitches() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let interval = try #require(Pitch.c4.interval(to: .e4))

        try table.transpose(by: interval)

        #expect(table.pitchRange?.lowerBound == .e4)
    }

    @Test
    func transpose_someNotes_keepsTheTableSorted() throws {
        var table = NoteTableSB()

        table.insert(attack: 0, duration: 1, pitch: .c4)

        let noteID2 = table.insert(attack: 0, duration: 1, pitch: .e4)

        try table.transpose(by: #require(Pitch.e4.interval(to: .e3)), noteIDs: [noteID2])

        #expect(table.map(\.startPitch) == [.c4, .e3])
    }
}

// swiftlint:enable file_length

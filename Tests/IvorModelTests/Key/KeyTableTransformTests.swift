// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct KeyTableTransformTests {
}

// MARK: -

extension KeyTableTransformTests {
    @Test
    func augment_factorOfOne_changesNothing() throws {
        let original = try makeKeyTable([(1, 2), (3, -1)])
        var table = original

        try table.augment(by: 1)

        #expect(table == original)
    }

    @Test
    func augment_invalidFactorThrows() throws {
        var table = try makeKeyTable([(1, 2)])

        #expect(throws: KeyTable<ScoreTime>.Error.invalidAugmentationFactor(frac(1, 2))) {
            try table.augment(by: frac(1, 2))
        }
    }

    @Test
    func augment_scalesFromAnchor() throws {
        var table = try makeKeyTable([(1, 2), (3, -1), (5, 0)])

        try table.augment(by: 2, anchor: 2)

        #expect(table.map(\.time) == [1, 4, 8])
        #expect(table.map(\.key) == [key(2), key(-1), key(0)])
    }

    @Test
    func augment_timeOverflowThrowsAndLeavesTheTableUnchanged() throws {
        var table = try makeWallKeyTable([(0, 0), (1_000, 1)])
        let lastTime = WallTime(UInt.max / 4)

        try table.insert(time: lastTime, key: key(2))

        let original = table

        #expect(throws: KeyTable<WallTime>.Error.augmentFailure(lastTime)) {
            try table.augment(by: 8)
        }

        #expect(Array(table) == Array(original))
    }

    @Test
    func augment_wallTime_scalesFromAnchor() throws {
        var table = try makeWallKeyTable([(1_000, 2), (3_000, -1), (5_000, 0)])

        try table.augment(by: 2, anchor: wallTime(2_000))

        #expect(table.map(\.time) == [wallTime(1_000), wallTime(4_000), wallTime(8_000)])
        #expect(table.map(\.key) == [key(2), key(-1), key(0)])
    }

    @Test
    func diminish_factorOfOne_changesNothing() throws {
        let original = try makeKeyTable([(1, 2), (3, -1)])
        var table = original

        try table.diminish(by: 1)

        #expect(table == original)
    }

    @Test
    func diminish_invalidFactorThrows() throws {
        var table = try makeKeyTable([(1, 2)])

        #expect(throws: KeyTable<ScoreTime>.Error.invalidDiminutionFactor(0)) {
            try table.diminish(by: 0)
        }
    }

    @Test
    func diminish_scalesFromAnchor() throws {
        var table = try makeKeyTable([(2, 2), (6, -1)])

        try table.diminish(by: 2)

        #expect(table.map(\.time) == [1, 3])
    }

    @Test
    func diminish_wallTime_scalesFromAnchor() throws {
        var table = try makeWallKeyTable([(2_000, 2), (6_000, -1)])

        try table.diminish(by: 2, anchor: wallTime(2_000))

        #expect(table.map(\.time) == [wallTime(2_000), wallTime(4_000)])
    }

    @Test
    func invert_keepsAtonal() throws {
        var table = KeyTable<ScoreTime>()

        try table.insert(time: 0,
                         key: .atonal)

        let emptied = table.invert(around: Pitch.c4...Pitch.g4)

        #expect(!emptied)
        #expect(table.first?.key == .atonal)
    }

    @Test
    func invert_mapsModeKeepsExtras() throws {
        let extras = sampleExtras("kept").inserting(Extra(name: "other", values: [.int(1)]))
        var table = KeyTable<ScoreTime>()

        // G major inverted around C4…G4 (G ↦ C) is C phrygian.
        try table.insert(time: 0,
                         key: key(1, .major),
                         extras: extras)
        try table.insert(time: 4,
                         key: key(2))

        let emptied = table.invert(around: Pitch.c4...Pitch.g4)

        #expect(!emptied)
        #expect(table.map(\.key) == [key(-4, .phrygian), key(-5)])
        #expect(table.first?.extras == extras)
    }

    @Test
    func invert_noteRange() throws {
        var table = try makeKeyTable([(0, 1), (4, 0)])

        let emptied = table.invert(around: NoteNumber(uintValue: 60)!...NoteNumber(uintValue: 67)!) // swiftlint:disable:this force_unwrapping

        #expect(!emptied)
        #expect(table.map(\.key) == [key(-4), key(-3)])
    }

    @Test
    func invert_noteRange_mapsMode() throws {
        var table = KeyTable<ScoreTime>()

        // A minor inverted around C4 is E♭ mixolydian.
        try table.insert(time: 0,
                         key: key(0, .minor))

        let emptied = table.invert(around: NoteNumber(uintValue: 60)!...NoteNumber(uintValue: 60)!) // swiftlint:disable:this force_unwrapping

        #expect(!emptied)
        #expect(table.first?.key == key(-4, .mixolydian))
        #expect(table.first?.key.tonic == .eFlat)
    }

    @Test
    func invert_unfittableEmptiesTable() throws {
        var table = try makeKeyTable([(0, 1)])

        try table.insert(time: 4,
                         key: #require(Key(accidentals: [PitchClass.fFlat, .bSharp])))

        let emptied = table.invert(around: Pitch.c4...Pitch.g4)

        #expect(emptied)
        #expect(table.isEmpty)
    }

    @Test
    func mapKeys_nilResultEmptiesTable() throws {
        var table = try makeKeyTable([(1, 2), (3, -1)])

        let emptied = table.mapKeys { $0 == key(-1) ? nil : $0 }

        #expect(emptied)
        #expect(table.isEmpty)
    }

    @Test
    func mapKeys_replacesEveryKey() throws {
        var table = try makeKeyTable([(1, 2), (3, -1)])
        let entryIDs = table.map(\.entryID)

        let emptied = table.mapKeys { _ in key(0) }

        #expect(!emptied)
        #expect(table.map(\.time) == [1, 3])
        #expect(table.map(\.key) == [key(0), key(0)])
        #expect(table.map(\.entryID) == entryIDs)
    }

    @Test
    func move_earlier_entryLandingOnZeroWins() throws {
        var table = try makeKeyTable([(0, 2), (2, -1), (3, 0)])

        table.move(by: DirectedDuration(duration: scoreDuration(2), direction: .backward))

        #expect(table.map(\.time) == [0, 1])
        #expect(table.map(\.key) == [key(-1), key(0)])
    }

    @Test
    func move_earlier_keepsLastEntryBeforeZeroAtZero() throws {
        var table = try makeKeyTable([(0, 2), (1, -1), (3, 0)])

        table.move(by: DirectedDuration(duration: scoreDuration(2), direction: .backward))

        #expect(table.map(\.time) == [0, 1])
        #expect(table.map(\.key) == [key(-1), key(0)])
    }

    @Test
    func move_later_shiftsEveryEntry() throws {
        var table = try makeKeyTable([(0, 2), (4, -1)])
        let ids = table.map(\.entryID)

        table.move(by: DirectedDuration(duration: scoreDuration(frac(1, 2)), direction: .forward))

        #expect(table.map(\.time) == [scoreTime(frac(1, 2)), scoreTime(frac(9, 2))])
        #expect(table.map(\.entryID) == ids)
    }

    @Test
    func move_wallTime_earlier_keepsLastEntryBeforeZeroAtZero() throws {
        var table = try makeWallKeyTable([(0, 2), (1_000, -1), (3_000, 0)])

        table.move(by: DirectedDuration(duration: wallDuration(2_000), direction: .backward))

        #expect(table.map(\.time) == [wallTime(0), wallTime(1_000)])
        #expect(table.map(\.key) == [key(-1), key(0)])
    }

    @Test
    func reverse_entryAtUpperBoundStays() throws {
        var table = try makeKeyTable([(0, 2), (4, -2), (8, -2)])

        table.reverse(within: 0...8)

        #expect(table.map(\.time) == [0, 4, 8])
        #expect(table.map(\.key) == [key(-2), key(2), key(-2)])
    }

    @Test
    func reverse_keepsExtrasOnLeadingAndAfter() throws {
        var table = KeyTable<ScoreTime>()

        try table.insert(time: 0, key: key(-3), extras: sampleExtras("minor"))
        try table.insert(time: 2, key: key(0))

        table.reverse(within: 1...4)

        #expect(table.map(\.time) == [0, 1, 3, 4])
        #expect(table.map(\.key) == [key(-3), key(0), key(-3), key(0)])
        #expect(table.map(\.extras) == [sampleExtras("minor"), nil, sampleExtras("minor"), nil])
    }

    @Test
    func reverse_leadingStretchAndKeyAfter() throws {
        //
        // 1♯ from 0, 2♯ from 3, 3♭ from 6; reversing 2…5 mirrors 2♯ (3…5) to 2…4 and the leading
        // 1♯ (2…3) to 4…5, and restates 2♯, which was in effect at 5, there.
        //
        var table = try makeKeyTable([(0, 1), (3, 2), (6, -3)])

        table.reverse(within: 2...5)

        #expect(table.map(\.time) == [0, 2, 4, 5, 6])
        #expect(table.map(\.key) == [key(1),
                                     key(2),
                                     key(1),
                                     key(2),
                                     key(-3)])
    }

    @Test
    func reverse_mirrorsSteps() throws {
        var table = try makeKeyTable([(0, 2), (4, -2)])

        table.reverse(within: 0...8)

        // 2♭ was in effect after the range, so it's restated at 8.
        #expect(table.map(\.time) == [0, 4, 8])
        #expect(table.map(\.key) == [key(-2), key(2), key(-2)])
    }

    @Test
    func reverse_noEntriesInRangeDoesNothing() throws {
        var table = try makeKeyTable([(0, 2), (10, -1)])
        let original = table

        table.reverse(within: 2...6)

        #expect(table == original)
    }

    @Test
    func reverse_sameKeyAfterWithOtherExtras_isRestated() throws {
        //
        // D holds throughout, but only the entry at 4 carries extras. Reversed within 0…8, the
        // mirrored entry at 4 is the one without, so the extras in effect after 8 are restated.
        //
        var table = try makeKeyTable([(0, 2)])
        let extras = sampleExtras("after")

        try table.insert(time: 4, key: key(2), extras: extras)

        table.reverse(within: ScoreTime(0)...8)

        #expect(table.last?.time == 8)
        #expect(table.last?.key == key(2))
        #expect(table.last?.extras == extras)
    }

    @Test
    func reverse_wallTime_mirrorsSteps() throws {
        var table = try makeWallKeyTable([(0, 2), (1_000, -1)])

        table.reverse(within: wallTime(0)...wallTime(2_000))

        #expect(table.map(\.time) == [wallTime(0), wallTime(1_000), wallTime(2_000)])
        #expect(table.map(\.key) == [key(-1), key(2), key(-1)])
    }

    @Test
    func transpose_interval_keepsMode() throws {
        var table = KeyTable<ScoreTime>()

        // D minor up a major second is E minor.
        try table.insert(time: 0, key: key(-1, .minor), extras: sampleExtras("kept"))

        let emptied = try table.transpose(by: #require(Pitch.c4.interval(to: .d4)))

        #expect(!emptied)
        #expect(table.first?.key == key(1, .minor))
        #expect(table.first?.key.tonic == .e)
        #expect(table.first?.extras == sampleExtras("kept"))
    }

    @Test
    func transpose_noteDistance() throws {
        var table = try makeKeyTable([(0, -1)])
        let up = DirectedInterval(interval: NoteDistance(uintValue: 1)!, direction: .ascending)    // swiftlint:disable:this force_unwrapping

        table.transpose(by: up)

        #expect(table.first?.key == key(-6))
    }

    @Test
    func transpose_ratio() throws {
        var fifth = try makeKeyTable([(0, 0)])
        var septimal = try makeKeyTable([(0, 0), (2, 1)])

        let fifthEmptied = try fifth.transpose(by: DirectedInterval(interval: #require(Ratio(numberValue: frac(3, 2))), direction: .ascending))
        let septimalEmptied = try septimal.transpose(by: DirectedInterval(interval: #require(Ratio(numberValue: frac(7, 4))), direction: .ascending))

        #expect(!fifthEmptied)
        #expect(fifth.first?.key == key(1))
        #expect(septimalEmptied)
        #expect(septimal.isEmpty)
    }

    @Test
    func transpose_unfittableEmptiesTable() throws {
        var table = try makeKeyTable([(0, 2)])

        try table.insert(time: 4,
                         key: #require(Key(accidentals: [PitchClass.fFlat, .bSharp])))

        let emptied = try table.transpose(by: #require(Pitch.c4.interval(to: .g4)))

        #expect(emptied)
        #expect(table.isEmpty)
        #expect(!table.hasExtras)
    }
}

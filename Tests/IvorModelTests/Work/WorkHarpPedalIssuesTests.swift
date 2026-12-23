// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// `Work.harpPedalIssues(partID:rules:)` as a whole: what it accepts, its ordering, wall time,
// and the rules' defaults.
struct WorkHarpPedalIssuesTests {
}

// MARK: -

extension WorkHarpPedalIssuesTests {
    @Test
    func harpPedalIssues_explicitRules_overrideThePartsOwn() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: HarpPedalFixture.lenientRules)

        #expect(try work.harpPedalIssues(partID: work.partIDs[0], rules: HarpPedalRules()).map(\.kind) == [.changeTooSoon])
    }

    @Test
    func harpPedalIssues_noRules_takesThePartsOwn() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: HarpPedalFixture.lenientRules)

        #expect(try work.harpPedalIssues(partID: work.partIDs[0]).isEmpty)
    }

    @Test
    func harpPedalRules_pedalHarpWithoutRules_isTheDefaults() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: nil)

        #expect(work.harpPedalRules(partID: work.partIDs[0]) == HarpPedalRules())
    }

    @Test
    func harpPedalRules_pedalHarpWithRules_isItsRules() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: HarpPedalFixture.lenientRules)

        #expect(work.harpPedalRules(partID: work.partIDs[0]) == HarpPedalFixture.lenientRules)
    }

    @Test
    func harpPedalRules_rulesOnAnInstrumentThatIsNoPedalHarp_areIgnored() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: HarpPedalFixture.lenientRules, isPedalHarp: false)

        #expect(work.harpPedalRules(partID: work.partIDs[0]) == HarpPedalRules())
    }

    @Test
    func harpPedalRules_unknownPart_isTheDefaults() throws {
        let work = try HarpPedalFixture.pedalHarpWork(HarpPedalFixture.tightChangesPart(), rules: HarpPedalFixture.lenientRules)

        #expect(work.harpPedalRules(partID: PartID()) == HarpPedalRules())
    }

    @Test
    func issues_inWrittenTimeOrderErrorsFirst() throws {
        //
        // At 1: three pedals (an error) and too soon after 3/4 (a warning); at 1/2 an uncovered
        // note.
        //
        let part = try harpPart([WrittenNote(frac(1, 2), frac(1, 4), "F♯4")],
                                entries: [(0, ""), (frac(3, 4), "G♯"), (1, "C♯ D♯ A♯")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.uncoveredNote, .tooManyPedals, .changeTooSoon])
    }

    @Test
    func keyboardWork_throws() {
        let work = Work(content: .keyboardScore([Part(name: "K")], TempoMap(), MeterTable(), KeyTable()))

        #expect(throws: Work.Error.pitchNotationMismatch(expected: .standard)) {
            try work.harpPedalIssues(partID: work.partIDs[0])
        }
    }

    @Test
    func kind_severities() {
        let errors: [Work.HarpPedalIssue.Kind] = [.nonAdjacentPedalsOnOneFoot, .tooManyPedals, .uncoveredNote]
        let warnings: [Work.HarpPedalIssue.Kind] = [.adjacentPedalsOnOneFoot, .changeTooSoon, .gutStringRinging, .wireStringRinging]

        #expect(errors.allSatisfy { $0.severity == .error })
        #expect(warnings.allSatisfy { $0.severity == .warning })
    }

    @Test
    func partWithoutHarpPedals_hasNoIssues() throws {
        let part = try renderingPart([WrittenNote(0, frac(1, 4), "F♯4")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func rules_defaults() {
        let rules = HarpPedalRules()

        #expect(rules.changeTime == positiveSeconds(3))
        #expect(rules.samePedalTime == positiveSeconds(1))
        #expect(rules.wireRingTime == positiveSeconds(11))
        #expect(rules.wireStringTop == .f2)
    }

    @Test
    func strands_bothHandsShareTheSetting() throws {
        var part = try renderingStrandedPart([[WrittenNote(0, frac(1, 4), "F♯4")],
                                              [WrittenNote(0, frac(1, 4), .f3)]])

        part.harpPedals.insert(time: 0, pedals: HarpPedalFixture.fSharp)

        let issues = try harpIssues(part)

        #expect(try issues.map(\.noteID) == [harpNoteID(.f3, in: part)])
        #expect(issues.map(\.strandID) == [part.strands[1].strandID])
    }

    @Test
    func unknownPart_throws() throws {
        let part = try harpPart([], entries: [(0, "")])
        let work = renderingWork([part])
        let partID = PartID()

        #expect(throws: Work.Error.unknownPartID(partID)) {
            try work.harpPedalIssues(partID: partID)
        }
    }

    @Test
    func wallWork_measuresItsOwnSeconds() throws {
        var notes = NoteTable<WallTime, Pitch>()
        var harpPedals = HarpPedalTable<WallTime>()

        notes.insert(attack: wallTime(2_500), duration: wallDuration(500), pitch: .f4)
        harpPedals.insert(time: wallTime(0), pedals: .allNatural)
        harpPedals.insert(time: wallTime(1_000), pedals: HarpPedalFixture.fSharp)
        harpPedals.insert(time: wallTime(2_000),
                          pedals: HarpPedalFixture.fSharp.applying(HarpPedals.Changes([.g: .sharp])))

        let part = Part(name: "Harp", noteTable: notes, harpPedals: harpPedals)
        let work = Work(content: .standardWall([part], KeyTable()))
        let issues = try work.harpPedalIssues(partID: part.partID)

        #expect(issues.map(\.kind) == [.changeTooSoon, .uncoveredNote])
        #expect(issues.map(\.time) == [.wall(wallTime(2_000)), .wall(wallTime(2_500))])
    }
}

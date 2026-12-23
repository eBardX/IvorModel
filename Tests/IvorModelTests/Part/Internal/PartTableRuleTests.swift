// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct PartTableRuleTests {
}

// MARK: -

extension PartTableRuleTests {
    @Test
    func own_notApplied_isNone() {
        let rule = makeTableRule(applyTo: [.instrument], strandSelections: [.whole])

        #expect(rule.own(.dynamic, at: 0) { _ in [] } == Work.TableCarry.none)
    }

    @Test
    func own_someNotes_takesTheEntriesWithinTheirRange() {
        let entryID = EntryID()
        let range = scoreTime(1)...scoreTime(2)
        let rule = makeTableRule(strandRanges: [range],
                                 strandSelections: [.notes([NoteID()])])
        var asked: ClosedRange<ScoreTime>?

        let carry = rule.own(.dynamic, at: 0) { asked = $0; return [entryID] }

        #expect(carry == .entries([entryID]))
        #expect(asked == range)
    }

    @Test
    func own_someNotesWithNoRange_takesNoEntries() {
        let rule = makeTableRule(strandRanges: [nil],
                                 strandSelections: [.notes([])])

        #expect(rule.own(.dynamic, at: 0) { _ in [EntryID()] } == .entries([]))
    }

    @Test
    func own_strandNotChosen_isNone() {
        let rule = makeTableRule(strandSelections: [nil])

        #expect(rule.own(.dynamic, at: 0) { _ in [] } == Work.TableCarry.none)
    }

    @Test
    func own_wholeStrand_isAll() {
        let rule = makeTableRule(strandSelections: [.whole])

        #expect(rule.own(.dynamic, at: 0) { _ in [] } == .all)
    }

    @Test
    func shared_covered_isAll() {
        let rule = makeTableRule(strandSelections: [.notes([])])

        #expect(rule.shared(.pan, covered: true) { _ in [] } == .all)
    }

    @Test
    func shared_notApplied_isNone() {
        let rule = makeTableRule(applyTo: [.dynamic], alsoCarry: .all, strandSelections: [.whole])

        #expect(rule.shared(.pan, covered: true) { _ in [] } == Work.TableCarry.none)
    }

    @Test
    func shared_notCoveredNorOptedIn_isNone() {
        let rule = makeTableRule(strandSelections: [.whole])

        #expect(rule.shared(.pan, covered: false) { _ in [] } == Work.TableCarry.none)
    }

    @Test
    func shared_optedInForSomeNotes_takesTheEntriesWithinTheNotesRange() {
        let entryID = EntryID()
        let range = scoreTime(0)...scoreTime(3)
        let rule = makeTableRule(alsoCarry: [.pan],
                                 noteTimeRange: range,
                                 strandSelections: [.notes([NoteID()]), .whole])
        var asked: ClosedRange<ScoreTime>?

        let carry = rule.shared(.pan, covered: false) { asked = $0; return [entryID] }

        #expect(carry == .entries([entryID]))
        #expect(asked == range)
    }

    @Test
    func shared_optedInForWholeStrands_isAll() {
        let rule = makeTableRule(alsoCarry: [.pan], strandSelections: [.whole, nil])

        #expect(rule.shared(.pan, covered: false) { _ in [] } == .all)
    }

    @Test
    func takesWholeStrandsOnly() {
        #expect(makeTableRule(strandSelections: [.whole, nil]).takesWholeStrandsOnly)
        #expect(!makeTableRule(strandSelections: [.whole, .notes([])]).takesWholeStrandsOnly)
        #expect(!makeTableRule(strandSelections: [nil, nil]).takesWholeStrandsOnly)
    }
}

// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

// swiftlint:disable file_length

struct HarpPedalCheckerTests {
}

// MARK: -

extension HarpPedalCheckerTests {
    @Test
    func changesTooSoon_bothFeet_oneSecondApartIsFine() throws {
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "D♯"), (frac(1, 2), "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func changesTooSoon_bothFeet_timingIsTheFootFurthestShort() throws {
        //
        // At 3/4 (3 s), C♯ moves the left foot 2 s after its D♯ and G♯ the right foot 1 s after its
        // F♯: the right foot is further short of the 3 s recommended.
        //
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "D♯"), (frac(1, 2), "F♯"), (frac(3, 4), "C♯ G♯")])

        #expect(try harpIssues(part).compactMap(\.timing) == [Work.HarpPedalIssue.Timing(elapsed: wallDuration(1_000),
                                                                                         recommended: wallDuration(3_000))])
    }

    @Test
    func changesTooSoon_customRules_changeTime() throws {
        let part = try HarpPedalFixture.threeQuartersApartPart()
        let rules = HarpPedalRules(changeTime: positiveSeconds(1))

        #expect(try harpIssues(part, tempo: 120, rules: rules).isEmpty)
    }

    @Test
    func changesTooSoon_fermataHold_canMakeAChangePass() throws {
        //
        // Two seconds apart, too soon; with a fermata on the half note between, its hold doubles
        // it, so four seconds pass.
        //
        let plain = try harpPart([WrittenNote(frac(1, 4), frac(1, 2), .c4)],
                                 entries: [(0, ""), (frac(1, 4), "F♯"), (frac(3, 4), "G♯")])
        let held = try harpPart([WrittenNote(frac(1, 4), frac(1, 2), .c4, ScoreNotes.Ornamentation(fermata: Fermata()))],
                                entries: [(0, ""), (frac(1, 4), "F♯"), (frac(3, 4), "G♯")])

        #expect(try harpIssues(plain).map(\.kind) == [.changeTooSoon])
        #expect(try harpIssues(held).isEmpty)
    }

    @Test
    func changesTooSoon_firstEntry_isNotAChange() throws {
        let part = try harpPart([], entries: [(0, "F♯"), (frac(1, 4), "G♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func changesTooSoon_oneFoot_threeSecondsApartIsFine() throws {
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (1, "G♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func changesTooSoon_oneFoot_twoSecondsApartIsTooSoon() throws {
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (frac(3, 4), "G♯")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.changeTooSoon])
        #expect(issues.map(\.severity) == [.warning])
        #expect(try issues.map(\.entryID) == [harpEntryID(at: frac(3, 4), in: part)])
        #expect(issues.map(\.time) == [.score(scoreTime(frac(3, 4)))])
        #expect(issues.map(\.timing) == [Work.HarpPedalIssue.Timing(elapsed: wallDuration(2_000),
                                                                    recommended: wallDuration(3_000))])
    }

    @Test
    func changesTooSoon_otherFootBetween_doesNotResetTheFoot() throws {
        //
        // F♯ then G♯ on the right foot, two seconds apart; the left foot's D♯ between them puts
        // no limit on either.
        //
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (frac(1, 2), "D♯"), (frac(3, 4), "G♯")])

        #expect(try harpIssues(part).map(\.entryID) == [harpEntryID(at: frac(3, 4), in: part)])
    }

    @Test
    func changesTooSoon_samePedal_backAfterOneSecondIsFine() throws {
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (frac(1, 2), "F♮"), (frac(3, 4), "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func changesTooSoon_samePedal_underOneSecondIsTooSoon() throws {
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (frac(3, 8), "F♮")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.changeTooSoon])
        #expect(issues.map(\.timing) == [Work.HarpPedalIssue.Timing(elapsed: wallDuration(500),
                                                                    recommended: wallDuration(1_000))])
    }

    @Test
    func changesTooSoon_samePedalWithAnother_usesTheFullTime() throws {
        //
        // The second change moves F and G, so it isn't only the same pedal again.
        //
        let part = try harpPart([], entries: [(0, ""), (frac(1, 4), "F♯"), (frac(1, 2), "F♮ G♯")])

        #expect(try harpIssues(part).map(\.kind) == [.adjacentPedalsOnOneFoot, .changeTooSoon])
    }

    @Test
    func changesTooSoon_tempo_sameNotesPassAtSixtyAndFailAtOneTwenty() throws {
        let part = try HarpPedalFixture.threeQuartersApartPart()

        #expect(try harpIssues(part, tempo: 60).isEmpty)
        #expect(try harpIssues(part, tempo: 120).map(\.kind) == [.changeTooSoon])
    }

    @Test
    func combinations_adjacentPairOnOneFoot_isAWarning() throws {
        for changes in ["D♭ C♯", "C♯ B♭", "E♭ F♯", "F♯ G♯", "G♭ A♭"] {
            let issues = try harpChangeIssues(changes)

            #expect(issues.map(\.kind) == [.adjacentPedalsOnOneFoot], "\(changes)")
            #expect(issues.map(\.severity) == [.warning])
        }
    }

    @Test
    func combinations_issue_namesTheEntryAtItsWrittenTime() throws {
        let part = try harpPart([], entries: [(0, ""), (1, "E♭ A♭")])
        let issue = try #require(try harpIssues(part).first)

        #expect(try issue.entryID == harpEntryID(at: 1, in: part))
        #expect(issue.time == .score(1))
        #expect(issue.noteID == nil)
        #expect(issue.strandID == nil)
    }

    @Test
    func combinations_nonAdjacentPairOnOneFoot_isAnError() throws {
        for changes in ["D♭ B♭", "E♭ G♯", "E♭ A♭", "F♯ A♭"] {
            let issues = try harpChangeIssues(changes)

            #expect(issues.map(\.kind) == [.nonAdjacentPedalsOnOneFoot], "\(changes)")
            #expect(issues.map(\.severity) == [.error])
        }
    }

    @Test
    func combinations_onePedal_isFine() throws {
        #expect(try harpChangeIssues("F♯").isEmpty)
    }

    @Test
    func combinations_onePedalOnEachFoot_isFine() throws {
        #expect(try harpChangeIssues("D♯ F♯").isEmpty)
        #expect(try harpChangeIssues("B♭ E♭").isEmpty)
    }

    @Test
    func combinations_threeOrMorePedals_isOneError() throws {
        for changes in ["C♯ F♯ G♯", "D♭ C♯ A♭", "C♯ D♯ F♯ G♯"] {
            let issues = try harpChangeIssues(changes)

            #expect(issues.map(\.kind) == [.tooManyPedals], "\(changes)")
            #expect(issues.map(\.severity) == [.error])
        }
    }

    @Test
    func customRules_longestRingTime_canBeAnyRegisters() throws {
        //
        // C7 rings longest here, so it's found though C4, after it, no longer rings.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 8), .c7),
                                 WrittenNote(frac(1, 8), frac(1, 8), .c4)],
                                entries: [(0, ""), (frac(1, 2), "C♯")])
        let issues = try harpIssues(part,
                                    rules: HarpPedalRules(midLowRingTime: positiveSeconds(1),
                                                          midRingTime: positiveSeconds(1),
                                                          highRingTime: positiveSeconds(3)))

        #expect(issues.map(\.ringingString) == [HarpString(.c7)])
        #expect(issues.map(\.timing?.recommended) == [positiveSeconds(3).duration])
    }

    @Test
    func customRules_midLowRingTime() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, ""), (frac(1, 2), "C♯")])

        #expect(try harpIssues(part).map(\.kind) == [.gutStringRinging])
        #expect(try harpIssues(part, rules: HarpPedalRules(midLowRingTime: positiveSeconds(2))).isEmpty)
    }

    @Test
    func eachRingingStringOfTheLetter_forItsRegistersTime() throws {
        //
        // C4 rings for 4 seconds, C5 for 2 and C7 for 1; a change exactly that long after is fine.
        //
        let c4 = HarpString(.c4)
        let c5 = HarpString(.c5)
        let c7 = HarpString(.c7)
        let expected: [(time: Number, strings: [HarpString])] = [(time: frac(3, 16), strings: [c4, c5, c7]),
                                                                 (time: frac(1, 4), strings: [c4, c5]),
                                                                 (time: frac(1, 2), strings: [c4]),
                                                                 (time: 1, strings: [])]

        for (time, strings) in expected {
            let part = try harpPart([WrittenNote(0, frac(1, 8), .c4),
                                     WrittenNote(0, frac(1, 8), .c5),
                                     WrittenNote(0, frac(1, 8), .c7)],
                                    entries: [(0, ""), (time, "C♯")])
            let issues = try harpIssues(part)

            #expect(issues.map(\.ringingString) == strings, "\(time)")
            #expect(issues.map(\.timing?.recommended) == strings.map { HarpPedalRules().ringTime(of: $0).duration }, "\(time)")
        }
    }

    @Test
    func eachRingingStringOfTheLetter_lowestFirst() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c5),
                                 WrittenNote(frac(1, 4), frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .d4)],
                                entries: [(0, ""), (frac(3, 8), "C♯")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.gutStringRinging, .gutStringRinging])
        #expect(issues.map(\.ringingString) == [HarpString(.c4), HarpString(.c5)])
        #expect(try issues.map(\.noteID) == [harpNoteID(.c4, in: part), harpNoteID(.c5, in: part)])
    }

    @Test
    func fix_conflictingPitches_haveNoFix() throws {
        //
        // The grace note needs C♯ and the main note C♮: no one setting plays both.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 2), "C♯4", ScoreNotes.Ornamentation(graceBefore: graceFigure([.c4])))],
                                entries: [(0, "")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.uncoveredNote])
        #expect(issues.map(\.fix) == [nil])
    }

    @Test
    func fix_doubleAccidental_hasNoFix() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "F𝄪4")],
                                entries: [(0, "")])

        #expect(try harpIssues(part).map(\.fix) == [nil])
    }

    @Test
    func fix_glidingNote_fixCoversItsEndPitch() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4, endPitch: "E♭4")],
                                entries: [(0, "")])

        #expect(try harpIssues(part).map(\.fix) == [HarpPedals.Changes([.e: .flat])])
    }

    @Test
    func fix_graceBeforeTheBeat_coveredGrace_entryAtTheAttack_fixIsAtTheAttack() throws {
        //
        // The grace D sounds before the beat, covered; the main C♯ isn't. A change before the
        // grace note would be undone by the entry at 1/2, so the fix goes there, as written.
        //
        let issues = try harpIssues(HarpPedalFixture.graceBeforeTheBeatPart(.e4, "C♯4", grace: .d4, entries: [(0, ""), (frac(1, 2), "G♯")]),
                                    interpretationRules: HarpPedalFixture.beforeTheBeatRules)

        #expect(issues.map(\.fix) == [HarpPedals.Changes([.c: .sharp])])
        #expect(issues.map(\.fixTime) == [.score(scoreTime(frac(1, 2)))])
    }

    @Test
    func fix_graceBeforeTheBeat_fixIsBeforeTheGraceNote() throws {
        //
        // The grace C♯ takes its time from the end of F4, so it sounds before the beat at 1/2: the
        // fix belongs at F4's attack, the latest time before it.
        //
        let issues = try harpIssues(HarpPedalFixture.graceBeforeTheBeatPart(.e4, .d4, grace: "C♯4", entries: [(0, "")]),
                                    interpretationRules: HarpPedalFixture.beforeTheBeatRules)

        #expect(issues.map(\.kind) == [.uncoveredNote])
        #expect(issues.map(\.fix) == [HarpPedals.Changes([.c: .sharp])])
        #expect(issues.map(\.fixTime) == [.score(scoreTime(frac(1, 4)))])
    }

    @Test
    func fix_graceBeforeTheBeat_leadIn_fixIsAtTheStart() throws {
        //
        // The grace C♯ before the first note sounds in the lead-in, which the entry at the work's
        // start covers.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 2), .d4, slashedGrace("C♯4"))],
                                entries: [(0, "")])
        let issues = try harpIssues(part, interpretationRules: HarpPedalFixture.beforeTheBeatRules)

        #expect(issues.map(\.fix) == [HarpPedals.Changes([.c: .sharp])])
        #expect(issues.map(\.fixTime) == [.score(.zero)])
    }

    @Test
    func fix_graceBeforeTheBeat_noTimeAfterTheNoteNeedingTheOldPosition_hasNoFix() throws {
        //
        // The C♮ before sounds until the grace C♯ does, with nothing written between them.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 2), .c4),
                                 WrittenNote(frac(1, 2), frac(1, 2), .d4, slashedGrace("C♯4"))],
                                entries: [(0, "")])
        let issues = try harpIssues(part, interpretationRules: HarpPedalFixture.beforeTheBeatRules)

        #expect(issues.map(\.kind) == [.uncoveredNote])
        #expect(issues.map(\.fix) == [nil])
        #expect(issues.map(\.fixTime) == [nil])
    }

    @Test
    func fix_graceNote_fixCoversTheGraceAndTheMainNote() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 2), "C♯4", ScoreNotes.Ornamentation(graceBefore: graceFigure(["D♯4"])))],
                                entries: [(0, "")])

        #expect(try harpIssues(part).map(\.fix) == [HarpPedals.Changes([.c: .sharp, .d: .sharp])])
    }

    @Test
    func fix_leadInGraceNote_coveredAtTheWrittenAttack_hasNoFix() throws {
        //
        // The grace note sounds before the entry at 1/4, so it's uncovered; but the setting at
        // the written attack already covers it, so an entry there would change nothing.
        //
        let rules = InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))
        let part = try harpPart([WrittenNote(frac(1, 4),
                                             frac(1, 2),
                                             .c4,
                                             ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true)))],
                                entries: [(frac(1, 4), "")])
        let issues = try harpIssues(part, interpretationRules: rules)

        #expect(issues.map(\.kind) == [.uncoveredNote])
        #expect(issues.map(\.fix) == [nil])
    }

    @Test
    func fix_movingAPedalOnTheOtherFoot_isOffered() throws {
        let part = try harpPart([WrittenNote(1, frac(1, 4), "C♯4")],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).map(\.fix) == [HarpPedals.Changes([.c: .sharp])])
    }

    @Test
    func fix_noteBeforeTheFirstEntry_fixIsFromAllNaturals() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "C♯4"),
                                 WrittenNote(frac(1, 4), frac(1, 4), .d4)],
                                entries: [(frac(1, 4), "F♯")])

        #expect(try harpIssues(part).map(\.fix) == [HarpPedals.Changes([.c: .sharp])])
    }

    @Test
    func fix_otherKinds_haveNoFix() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, ""), (2, "D♭ E♭ G♭")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.tooManyPedals])
        #expect(issues.map(\.fix) == [nil])
    }

    @Test
    func fix_pairingPedalsAtTheNextEntry_isNotOffered() throws {
        //
        // After a C♯ at 1/2, the entry at 1 would move C back along with B.
        //
        let part = try harpPart([WrittenNote(frac(1, 2), frac(1, 4), "C♯4")],
                                entries: [(0, ""), (1, "B♭")])

        #expect(try harpIssues(part).map(\.fix) == [nil])
    }

    @Test(arguments: ["B♭", "D♯", "E♭ G♯"])
    func fix_pairingPedalsWithAnEntrysOwn_isNotOffered(changes: String) throws {
        //
        // With C♯, the entry would move two pedals on the left foot, adjacent or not, or three.
        //
        let part = try harpPart([WrittenNote(1, frac(1, 4), "C♯4")],
                                entries: [(0, ""), (1, changes)])

        #expect(try harpIssues(part).first { $0.kind == .uncoveredNote }?.fix == nil)
    }

    @Test
    func fix_trill_fixCoversThePartnerNote() throws {
        let trill = try ornament(.trill,
                                 .step(.above, written: nil),
                                 ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 12))))

        //
        // With no key, E4's trill goes up a whole step, to F♯4; E is already natural.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .e4, ScoreNotes.Ornamentation(ornament: trill))],
                                entries: [(0, "")])

        #expect(try harpIssues(part).map(\.fix) == [HarpPedals.Changes([.f: .sharp])])
    }

    @Test
    func fix_uncoveredNote_fixIsFromTheSettingAtItsAttack() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "F♯4"),
                                 WrittenNote(frac(1, 2), frac(1, 4), .f4)],
                                entries: [(0, "F♯ B♭")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.time) == [.score(scoreTime(frac(1, 2)))])
        #expect(issues.map(\.fix) == [HarpPedals.Changes([.f: .natural])])
        #expect(issues.map(\.fixTime) == [.score(scoreTime(frac(1, 2)))])
    }

    @Test
    func lastAttackOfTheString_counts() throws {
        //
        // C4 at 0 and again at 1/4: the change at 1 is 3 s after its last attack.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .c4)],
                                entries: [(0, ""), (1, "C♯")])

        let timing = Work.HarpPedalIssue.Timing(elapsed: wallDuration(3_000),
                                                recommended: wallDuration(4_000))

        #expect(try harpIssues(part).map(\.timing) == [timing])
    }

    @Test
    func muffleBetween_clearsTheWarning() throws {
        var part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, ""), (frac(1, 2), "C♯")])

        part.harpMuffles.insert(time: scoreTime(frac(1, 4)), muffle: .strings([HarpString(.c4)]))

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func otherLetter_doesNotRing() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .d4)],
                                entries: [(0, ""), (frac(1, 2), "C♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func replayOfTheSameString_atTheChange() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 2), frac(1, 4), "C♯4")],
                                entries: [(0, ""), (frac(1, 2), "C♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func respelling_isASpellingTheSettingPlays() throws {
        let sharpE = try harpPart([WrittenNote(0, frac(1, 4), "F♯4"), WrittenNote(frac(1, 4), frac(1, 4), .f4)],
                                  entries: [(0, "E♯ F♯")])
        let doubleSharp = try harpPart([WrittenNote(0, frac(1, 4), "F𝄪4")], entries: [(0, "")])
        let octave = try harpPart([WrittenNote(0, frac(1, 4), .c4)], entries: [(0, "B♯ C♯")])

        #expect(try harpIssues(sharpE).filter { $0.kind == .uncoveredNote }.map(\.respelling) == ["E♯4"])
        #expect(try harpIssues(doubleSharp).map(\.respelling) == [.g4])
        #expect(try harpIssues(octave).map(\.respelling) == ["B♯3"])
    }

    @Test
    func respelling_isGivenBesideTheFix() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "E♯4")], entries: [(0, "")])
        let issue = try #require(harpIssues(part).first)

        #expect(issue.respelling == .f4)
        #expect(issue.fix != nil)
    }

    @Test
    func respelling_noneWhenItWouldNotHelp() throws {
        let noOther = try harpPart([WrittenNote(0, frac(1, 4), .d4)], entries: [(0, "D♯")])
        let notInForce = try harpPart([WrittenNote(0, frac(1, 4), "F♯4")], entries: [(0, "")])
        let glide = try harpPart([WrittenNote(0, frac(1, 4), "E♯4", endPitch: .g4)], entries: [(0, "")])
        let grace = try harpPart([WrittenNote(0, frac(1, 4), "E♯4", slashedGrace(.g4))], entries: [(0, "")])
        let taken = try harpPart([WrittenNote(0, frac(1, 4), "E♯4"), WrittenNote(0, frac(1, 4), .f4)], entries: [(0, "")])

        for part in [noOther, notInForce, glide, grace, taken] {
            let issues = try harpIssues(part).filter { $0.kind == .uncoveredNote }

            #expect(!issues.isEmpty)
            #expect(issues.allSatisfy { $0.respelling == nil })
        }
    }

    @Test
    func ringingGutString_isAWarningAtTheChange() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .e4)],
                                entries: [(0, ""), (frac(1, 2), "C♯")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.gutStringRinging])
        #expect(issues.map(\.severity) == [.warning])
        #expect(issues.map(\.ringingString) == [HarpString(.c4)])
        #expect(try issues.map(\.entryID) == [harpEntryID(at: frac(1, 2), in: part)])
        #expect(issues.map(\.time) == [.score(scoreTime(frac(1, 2)))])
        #expect(issues.map(\.timing) == [Work.HarpPedalIssue.Timing(elapsed: wallDuration(2_000),
                                                                    recommended: wallDuration(4_000))])
    }

    @Test
    func ringTime_runsFromTheAttack() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4)],
                                entries: [(0, ""), (1, "C♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func uncoveredNotes_doubleAccidental_isNeverCovered() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "F𝄪4"),
                                 WrittenNote(frac(1, 4), frac(1, 4), "B𝄫4")],
                                entries: [(0, "F♯ B♭")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.uncoveredNote, .uncoveredNote])
        #expect(issues.map(\.severity) == [.error, .error])
    }

    @Test
    func uncoveredNotes_enharmonicString_doesNotCover() throws {
        //
        // With E sharp, the E♯ string sounds F, but a written F♮ still needs the F pedal natural.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), "E♯4"),
                                 WrittenNote(frac(1, 4), frac(1, 4), .f4)],
                                entries: [(0, "E♯ F♯")])

        #expect(try harpIssues(part).map(\.noteID) == [harpNoteID(.f4, in: part)])
    }

    @Test
    func uncoveredNotes_everyAccidental_coveredOnlyByItsOwnPedal() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "F♯4"),
                                 WrittenNote(frac(1, 4), frac(1, 4), "B♭4"),
                                 WrittenNote(frac(1, 2), frac(1, 4), .c4),
                                 WrittenNote(frac(3, 4), frac(1, 4), .f4),
                                 WrittenNote(1, frac(1, 4), .b4),
                                 WrittenNote(frac(5, 4), frac(1, 4), "C♯4")],
                                entries: [(0, "F♯ B♭")])
        let issues = try harpIssues(part)
        let entryID = try harpEntryID(at: 0, in: part)

        #expect(try issues.map(\.noteID) == [harpNoteID(.f4, in: part), harpNoteID(.b4, in: part), harpNoteID("C♯4", in: part)])
        #expect(issues.map(\.time) == [.score(scoreTime(frac(3, 4))), .score(1), .score(scoreTime(frac(5, 4)))])
        #expect(issues.allSatisfy { $0.entryID == entryID && $0.strandID == part.strands[0].strandID })
    }

    @Test
    func uncoveredNotes_glidingNote_endPitchIsChecked() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4, endPitch: "E♭4")],
                                entries: [(0, "")])

        #expect(try harpIssues(part).map(\.noteID) == [harpNoteID(.c4, in: part)])
    }

    @Test
    func uncoveredNotes_graceNote_isCheckedAndReportedAtItsMainNote() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 2), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure(["D♯4"])))],
                                entries: [(0, "")])
        let issues = try harpIssues(part)

        #expect(try issues.map(\.noteID) == [harpNoteID(.c4, in: part)])
        #expect(issues.map(\.time) == [.score(0)])
    }

    @Test
    func uncoveredNotes_leadInGraceNote_beforeALaterFirstEntryIsUncovered() throws {
        //
        // Only an entry at the work's start covers what sounds before it: the grace note before
        // the beat at 1/4 sounds before the entry there.
        //
        let rules = InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))
        let part = try harpPart([WrittenNote(frac(1, 4),
                                             frac(1, 2),
                                             .c4,
                                             ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true)))],
                                entries: [(frac(1, 4), "")])
        let issues = try harpIssues(part, interpretationRules: rules)

        #expect(try issues.map(\.noteID) == [harpNoteID(.c4, in: part)])
        #expect(issues.map(\.entryID) == [nil])
    }

    @Test
    func uncoveredNotes_leadInGraceNote_coveredByTheEntryAtTimeZero() throws {
        let rules = InterpretationRules(grace: GraceRules(slashedPlacement: .beforeBeat))
        let part = try harpPart([WrittenNote(0, frac(1, 2), .c4, ScoreNotes.Ornamentation(graceBefore: graceFigure([.d4], isSlashed: true)))],
                                entries: [(0, "")])

        #expect(try harpIssues(part, interpretationRules: rules).isEmpty)
    }

    @Test
    func uncoveredNotes_noteAtAnEntry_isPlayedWithItsSetting() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f4),
                                 WrittenNote(1, frac(1, 4), "F♯4")],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func uncoveredNotes_noteBeforeTheFirstEntry_isUncovered() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .c4),
                                 WrittenNote(frac(1, 4), frac(1, 4), .d4)],
                                entries: [(frac(1, 4), "")])
        let issues = try harpIssues(part)

        #expect(try issues.map(\.noteID) == [harpNoteID(.c4, in: part)])
        #expect(issues.map(\.entryID) == [nil])
    }

    @Test
    func uncoveredNotes_trill_partnerNoteIsChecked() throws {
        let trill = try ornament(.trill,
                                 .step(.above, written: nil),
                                 ScoreNotes.OrnamentExecution(rate: .noteValue(positiveDur(1, 12))))

        //
        // With no key, E4's trill goes up a whole step, to F♯4.
        //
        let uncovered = try harpPart([WrittenNote(0, frac(1, 4), .e4, ScoreNotes.Ornamentation(ornament: trill))],
                                     entries: [(0, "")])
        let covered = try harpPart([WrittenNote(0, frac(1, 4), .e4, ScoreNotes.Ornamentation(ornament: trill))],
                                   entries: [(0, "F♯")])

        #expect(try harpIssues(uncovered).map(\.noteID) == [harpNoteID(.e4, in: uncovered)])
        #expect(try harpIssues(covered).isEmpty)
    }

    @Test
    func unplayableMuffles_areErrorsAtTheirEntries() throws {
        //
        // The one at 1 is too wide by itself; at 2, the second is with the first.
        //
        var part = try harpPart([], entries: [(0, "")])

        for (time, text) in [(1, "C4 C5 C6"), (2, "C4 C5"), (2, "bass"), (2, "C6"), (3, "C4 E4 G4 C5")] {
            try part.harpMuffles.insert(time: scoreTime(Number(time)), muffle: HarpMuffle(parsing: text))
        }

        let issues = try harpIssues(part)
        let entries = Array(part.harpMuffles)

        #expect(issues.map(\.kind) == [.unplayableMuffle, .unplayableMuffle])
        #expect(issues.map(\.entryID) == [entries[0].entryID, entries[3].entryID])
        #expect(issues.map(\.time) == [.score(scoreTime(1)), .score(scoreTime(2))])
    }

    @Test
    func wireStrings_areNotChecked() throws {
        //
        // The F2 is a wire string, judged by the wire-string rule alone.
        //
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f2)],
                                entries: [(0, ""), (frac(1, 2), "F♯")])

        #expect(try harpIssues(part).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_bassMuffle_followsTheRulesWireStringTop() throws {
        //
        // An F3 rings: with the wire strings up to F3, the bass muffle damps it.
        //
        var part = try harpPart([WrittenNote(0, frac(1, 4), .f3)],
                                entries: [(0, ""), (1, "F♯")])
        let rules = HarpPedalRules(wireStringTop: .f3)

        #expect(try harpIssues(part, rules: rules).map(\.ringingString) == [HarpString(.f3)])

        part.harpMuffles.insert(time: scoreTime(frac(1, 2)), muffle: .bassWire)

        #expect(try harpIssues(part, rules: rules).isEmpty)
    }

    @Test
    func wireStringsRinging_customRules_wireStringTop() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f3)],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).isEmpty)
        #expect(try harpIssues(part, rules: HarpPedalRules(wireStringTop: .f3)).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_fermataHold_beforeTheMuffle_stillClears() throws {
        var part = try ringingWirePart(muffles: [(frac(1, 2), "F2")])

        part.markTable.insert(time: 0, mark: quarterFermataMark(1))

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func wireStringsRinging_muffleAfterTheChange_doesNotClear() throws {
        #expect(try harpIssues(ringingWirePart(muffles: [(frac(5, 4), "all")])).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_muffleAtTheAttack_doesNotClear() throws {
        #expect(try harpIssues(ringingWirePart(muffles: [(0, "F2")])).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_muffleAtTheChange_clearsTheWarning() throws {
        #expect(try harpIssues(ringingWirePart(muffles: [(1, "F2")])).isEmpty)
    }

    @Test
    func wireStringsRinging_muffleBeforeAReplay_onlyClearsWhatItDamps() throws {
        //
        // F2 and F1 both ring; a muffle of F2 leaves F1, the last attacked, ringing.
        //
        let part = try ringingWirePart(muffles: [(frac(3, 4), "F2")],
                                       notes: [WrittenNote(frac(1, 2), frac(1, 4), .f1)])

        #expect(try harpIssues(part).map(\.ringingString) == [HarpString(.f1)])
    }

    @Test(arguments: ["all", "bass", "E2–G2", "F2", "C2 F2"])
    func wireStringsRinging_muffleBetween_clearsTheWarning(text: String) throws {
        #expect(try harpIssues(ringingWirePart(muffles: [(frac(1, 2), text)])).isEmpty)
    }

    @Test(arguments: ["G2", "F3", "G2–C3"])
    func wireStringsRinging_muffleOfOtherStrings_doesNotClear(text: String) throws {
        #expect(try harpIssues(ringingWirePart(muffles: [(frac(1, 2), text)])).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_noMuffle_warnsWithTheRingingString() throws {
        let issues = try harpIssues(ringingWirePart(muffles: []))

        #expect(issues.map(\.kind) == [.wireStringRinging])
        #expect(issues.map(\.ringingString) == [HarpString(.f2)])
    }

    @Test
    func wireStringsRinging_otherLetter_doesNotRing() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .e2)],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func wireStringsRinging_replayInAnotherOctave_isNoReplay() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f1),
                                 WrittenNote(1, frac(1, 4), "F♯2")],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).map(\.kind) == [.wireStringRinging])
    }

    @Test
    func wireStringsRinging_replayOfTheSameString_atTheChange() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f2),
                                 WrittenNote(1, frac(1, 4), "F♯2")],
                                entries: [(0, ""), (1, "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func wireStringsRinging_ringingWireString_isAWarningAtTheChange() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), .f2),
                                 WrittenNote(frac(1, 2), frac(1, 4), .c4)],
                                entries: [(0, ""), (1, "F♯")])
        let issues = try harpIssues(part)

        #expect(issues.map(\.kind) == [.wireStringRinging])
        #expect(issues.map(\.severity) == [.warning])
        #expect(try issues.map(\.noteID) == [harpNoteID(.f2, in: part)])
        #expect(try issues.map(\.entryID) == [harpEntryID(at: 1, in: part)])
        #expect(issues.map(\.time) == [.score(1)])
        #expect(issues.map(\.timing) == [Work.HarpPedalIssue.Timing(elapsed: wallDuration(4_000),
                                                                    recommended: wallDuration(11_000))])
    }

    @Test
    func wireStringsRinging_ringTime_runsFromTheAttack() throws {
        //
        // Attacked at 0 and held two whole notes (8 s); the change at 3 is 12 s after the attack.
        //
        let part = try harpPart([WrittenNote(0, 2, .f2)],
                                entries: [(0, ""), (3, "F♯")])

        #expect(try harpIssues(part).isEmpty)
    }

    @Test
    func wireStringsRinging_stringsAboveTheWireRange_areNotChecked() throws {
        let part = try harpPart([WrittenNote(0, frac(1, 4), "G♯2"),
                                 WrittenNote(frac(1, 4), frac(1, 4), .a2)],
                                entries: [(0, "G♯"), (1, "G♮ A♯")])

        //
        // The G♯2 is a wire string; the A2 above G2 isn't.
        //
        let issues = try harpIssues(part)

        #expect(try issues.filter { $0.kind == .wireStringRinging }.map(\.noteID) == [harpNoteID("G♯2", in: part)])
    }
}

// swiftlint:enable file_length

// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorSMPTE
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiSexp
import XestiTools

// swiftlint:disable file_length

struct WorkTests {
}

// MARK: -

extension WorkTests {
    @Test
    func aggregatePitchRange_spansEveryPartWithNotes() throws {
        let parts = try [Part(name: "Empty"),
                         renderingPart([WrittenNote(0, 1, .e4)]),
                         renderingPart([WrittenNote(0, 1, .c4), WrittenNote(1, 1, .g4)])]

        #expect(Work.aggregatePitchRange(of: parts) == Pitch.c4...Pitch.g4)
        #expect(Work.aggregatePitchRange(of: [parts[0]]) == nil)
    }

    @Test
    func codable_extrasRoundTrip() throws {
        let work = Work(name: "Cue", extras: makeTimeCodeExtras())
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.extras == work.extras)
    }

    @Test
    func codable_goldenAbsoluteScore() throws {
        try expectGoldenEncoding(.absoluteScore, built: WorkGoldenFixture.absoluteScoreWork)
    }

    @Test
    func codable_goldenAbsoluteWall() throws {
        try expectGoldenEncoding(.absoluteWall, built: WorkGoldenFixture.absoluteWallWork)
    }

    @Test
    func codable_goldenKeyboardScore() throws {
        try expectGoldenEncoding(.keyboardScore, built: WorkGoldenFixture.keyboardScoreWork)
    }

    @Test
    func codable_goldenKeyboardWall() throws {
        try expectGoldenEncoding(.keyboardWall, built: WorkGoldenFixture.keyboardWallWork)
    }

    @Test
    func codable_goldenStandardScore() throws {
        try expectGoldenEncoding(.standardScore, built: WorkGoldenFixture.standardScoreWork)
    }

    @Test
    func codable_goldenStandardWall() throws {
        try expectGoldenEncoding(.standardWall, built: WorkGoldenFixture.standardWallWork)
    }

    @Test
    func codable_infoRoundTrips() throws {
        let work = Work(name: "Aubade", info: makeWorkInfo())
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.info == work.info)
    }

    @Test
    func codable_instrumentChangeTimeRoundTrips() throws {
        let work = Work(instrumentChangeTime: positiveSeconds(8))
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.instrumentChangeTime == positiveSeconds(8))
        #expect(try workJSONObject(Work(name: "Cue"))["instrumentChangeTime"] == nil)
    }

    @Test
    func codable_missingInfoIsError() throws {
        let data = try JSONEncoder().encode(Work(name: "Cue"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["info"] != nil)

        object["info"] = nil

        let badData = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: badData)
        }
    }

    @Test
    func codable_missingTargetGradeIsError() throws {
        var object = try workJSONObject(Work(name: "Cue"))

        #expect(object["targetGrade"] as? String == "professional")

        object["targetGrade"] = nil

        let badData = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: badData)
        }
    }

    @Test
    func codable_noExtrasOmitsKey() throws {
        let data = try JSONEncoder().encode(Work(name: "Cue"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["extras"] == nil)
        #expect(try JSONDecoder().decode(Work.self, from: data).extras == nil)
    }

    @Test
    func codable_normalizesName() throws {
        let data = try JSONEncoder().encode(Work(name: "Cue"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["name"] = "  Sketch \t 3 "

        let decoded = try JSONDecoder().decode(Work.self,
                                               from: JSONSerialization.data(withJSONObject: object))

        #expect(decoded.name == "Sketch 3")
    }

    @Test
    func codable_omitsNilRules() throws {
        let data = try JSONEncoder().encode(Work(name: "Plain"))
        let object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(object["interpretationRules"] == nil)
    }

    @Test
    func codable_roundTripsRulesAndMarks() throws {
        let work = makeRuledWork()
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))
        let part = try #require(standardScoreParts(of: decoded).first)

        #expect(decoded.interpretationRules == ruledWorkRules())
        #expect(part.interpretationRules == ruledPartRules())
        #expect(part.markTable.map(\.mark) == [.caesura(nil)])
        #expect(part.markTable.map(\.time) == [1])
    }

    @Test
    func codable_sharedNoteIDsDecodeDistinct() throws {
        // Note IDs are never saved (see `NoteID`), so decoding gives every note a fresh one:
        // even a work built with shared IDs (`Work.init` doesn't check) decodes with none.
        let (violin, cello) = makePartsSharingNotes()
        let data = try JSONEncoder().encode(Work(content: .standardScore([violin, cello], TempoMap(), MeterTable(), KeyTable())))
        let decoded = try JSONDecoder().decode(Work.self, from: data)

        #expect(decoded.noteCount == 4)
        #expect(decoded.content.firstDuplicateNoteID == nil)
    }

    @Test
    func codable_targetGradesRoundTrip() throws {
        let part = try renderingPart([WrittenNote(0, 1, "C4")])
        var overridden = try renderingPart([WrittenNote(0, 1, "D4")])

        overridden.targetGrade = .professional

        let work = Work(content: .standardScore([part, overridden], TempoMap(), MeterTable(), KeyTable()),
                        targetGrade: .amateur)
        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.targetGrade == .amateur)
        #expect(decoded.targetGrade(for: part.partID) == .amateur)
        #expect(decoded.targetGrade(for: overridden.partID) == .professional)
    }

    @Test
    func comparable() {
        let alpha = Work(name: "Alpha")
        let beta  = Work(name: "Beta")

        #expect(alpha < beta)
        #expect(!(beta < alpha))
    }

    @Test
    func currentVersion() {
        #expect(Work.currentVersion == 1)
    }

    @Test
    func duplicated() {
        let part = Part<ScoreTime, Pitch>(name: "Viola")
        let original = Work(name: "Quartet", content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        let duplicate = original.duplicated()

        #expect(duplicate.workID != original.workID)
        #expect(duplicate.name == original.name)
        #expect(duplicate.partCount == original.partCount)
        #expect(duplicate.partName(at: 0) == original.partName(at: 0))
    }

    @Test
    func duplicated_keepsExtras() {
        let original = Work(name: "Cue", extras: makeTimeCodeExtras())

        #expect(original.duplicated().extras == original.extras)
    }

    @Test
    func duplicated_keepsInfo() {
        let original = Work(name: "Aubade", info: makeWorkInfo())

        #expect(original.duplicated().info == original.info)
    }

    @Test
    func duplicated_keepsInstrumentChangeTime() {
        #expect(Work(instrumentChangeTime: positiveSeconds(8)).duplicated().instrumentChangeTime == positiveSeconds(8))
    }

    @Test
    func duplicated_keepsRules() {
        #expect(makeRuledWork().duplicated().interpretationRules == ruledWorkRules())
    }

    @Test
    func duplicated_keepsTargetGrade() {
        let work = Work(targetGrade: .amateur)

        #expect(work.duplicated().targetGrade == .amateur)
    }

    @Test
    func duplicated_ofLockedWork_isUnlocked() {
        var original = Work(name: "Quartet")

        original.isLocked = true

        #expect(!original.duplicated().isLocked)
    }

    @Test
    func equality() {
        let work = Work(name: "My Work")

        #expect(work == work)   // swiftlint:disable:this identical_operands
    }

    @Test
    func equality_ignoresExtras() throws {
        var work = Work(name: "Cue")
        let original = work

        try work.modifyExtras { $0 = makeTimeCodeExtras() }

        #expect(work == original)
    }

    @Test
    func equality_ignoresInfo() {
        var work = Work(name: "Aubade")
        let original = work

        try? work.modifyInfo { $0.title = "Dawn" }

        #expect(work == original)
    }

    @Test
    func inequality() {
        let work1 = Work(name: "My Work")
        let work2 = Work(name: "My Work")

        #expect(work1 != work2)
    }

    @Test
    func init_defaults() {
        let work = Work()

        #expect(work.name.isEmpty)
        #expect(work.version == Work.currentVersion)
    }

    @Test
    func init_emptyExtrasBecomeNil() {
        #expect(Work(extras: Extras()).extras == nil)
    }

    @Test
    func init_emptyRulesAreStoredAsNil() {
        #expect(Work(interpretationRules: InterpretationRules()).interpretationRules == nil)
    }

    @Test
    func init_extras() {
        #expect(Work(name: "Cue", extras: makeTimeCodeExtras()).extras == makeTimeCodeExtras())
    }

    @Test
    func init_extrasDefaultToNil() {
        #expect(Work().extras == nil)
    }

    @Test
    func init_info() {
        let work = Work(name: "Aubade", info: makeWorkInfo())

        #expect(work.info == makeWorkInfo())
    }

    @Test
    func init_infoDefaultsToEmpty() {
        #expect(Work().info == Work.Info())
    }

    @Test
    func init_name() {
        let work = Work(name: "Symphony No. 1")

        #expect(work.name == "Symphony No. 1")
        #expect(work.version == Work.currentVersion)
    }

    @Test
    func init_normalizesName() {
        #expect(Work(name: "  Sketch  3\n").name == "Sketch 3")
        #expect(Work(name: " \t ").name.isEmpty)
    }

    @Test
    func init_targetGradeDefaultsToProfessional() {
        #expect(Work().targetGrade == .professional)
    }

    @Test
    func isLocked_default() {
        let work = Work()

        #expect(!work.isLocked)
    }

    @Test
    func isLocked_unlockingAllowsContentReplacement() throws {
        var work = Work(content: .standardWall([], KeyTable()))
        let part = Part<WallTime, Pitch>(name: "Cello")

        work.isLocked = true
        work.isLocked = false

        try work.replaceContent(with: .standardWall([part], KeyTable()))

        #expect(work.partCount == 1)
    }

    @Test
    func meterTable_wallWork_isNil() {
        let work = Work(content: .empty(timeBasis: .wall, pitchNotation: .standard))

        #expect(work.meterTable == nil)
    }

    @Test
    func modifyExtras() throws {
        var work = Work(name: "Cue")

        let result = try work.modifyExtras { extras in
            extras = makeTimeCodeExtras()

            return 42
        }

        #expect(result == 42)
        #expect(work.extras == makeTimeCodeExtras())
    }

    @Test
    func modifyExtras_emptyExtrasBecomeNil() throws {
        var work = Work(name: "Cue", extras: makeTimeCodeExtras())

        try work.modifyExtras { $0 = Extras() }

        #expect(work.extras == nil)
    }

    @Test
    func modifyExtras_lockedWork_throws() {
        var work = Work(name: "Cue")

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyExtras { $0 = makeTimeCodeExtras() }
        }
        #expect(work.extras == nil)
    }

    @Test
    func modifyInfo() throws {
        var work = Work(name: "Aubade")

        let result = try work.modifyInfo { info in
            info.title = " Aubade  in C "

            return 42
        }

        #expect(result == 42)
        #expect(work.info.title == "Aubade in C")
    }

    @Test
    func modifyInfo_lockedWork_throws() {
        var work = Work(name: "Aubade")

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.modifyInfo { $0.title = "Dawn" }
        }
        #expect(work.info.title == nil)
    }

    @Test
    func partCount_empty() {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.partCount == 0)
    }

    @Test
    func partCount_nonEmpty() {
        let part = Part<ScoreTime, Pitch>(name: "Piano")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.partCount == 1)
    }

    @Test
    func partName() {
        let part = Part<ScoreTime, Pitch>(name: "Violin")
        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.partName(at: 0) == "Violin")
    }

    @Test
    func pitchNotation_absolute() {
        let work = Work(content: .absoluteWall([], KeyTable()))

        #expect(work.pitchNotation == .absolute)
    }

    @Test
    func pitchNotation_keyboard() {
        let work = Work(content: .keyboardWall([], KeyTable()))

        #expect(work.pitchNotation == .keyboard)
    }

    @Test
    func pitchNotation_standard() {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.pitchNotation == .standard)
    }

    @Test
    func rename() throws {
        var work = Work(name: "Original")

        try work.rename(to: "Renamed")

        #expect(work.name == "Renamed")
    }

    @Test
    func rename_lockedWork_throws() {
        var work = Work(name: "Original")

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.rename(to: "Renamed")
        }
        #expect(work.name == "Original")
    }

    @Test
    func rename_normalizesName() throws {
        var work = Work(name: "Aubade")

        try work.rename(to: "  Sketch\n3 ")

        #expect(work.name == "Sketch 3")
    }

    @Test
    func replaceContent() throws {
        var work = Work(content: .standardWall([], KeyTable()))
        let part = Part<WallTime, Pitch>(name: "Cello")

        try work.replaceContent(with: .standardWall([part], KeyTable()))

        #expect(work.partIDs == [part.partID])
    }

    @Test
    func replaceContent_duplicateNoteID_throws() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))
        let (violin, cello) = makePartsSharingNotes()
        let sharedID = try #require(violin.strands[0].noteTable.first?.noteID)

        #expect(throws: Work.Error.duplicateNoteID(sharedID)) {
            try work.replaceContent(with: .standardScore([violin, cello], TempoMap(), MeterTable(), KeyTable()))
        }
        #expect(work.partIDs.isEmpty)
    }

    @Test
    func replaceContent_duplicateNoteIDWithinOnePart_throws() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))
        let (violin, _) = makePartsSharingNotes()
        var doubled = violin.strands[0].noteTable

        doubled.merge(with: violin.strands[0].noteTable)

        let part = Part<ScoreTime, Pitch>(name: "Violin", noteTable: doubled)

        #expect(throws: try Work.Error.duplicateNoteID(#require(violin.strands[0].noteTable.first?.noteID))) {
            try work.replaceContent(with: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        }
        #expect(work.partIDs.isEmpty)
    }

    @Test
    func replaceContent_duplicatePartID_throws() {
        var work = Work(content: .standardWall([], KeyTable()))
        let part = Part<WallTime, Pitch>(name: "Cello")

        #expect(throws: Work.Error.duplicatePartID(part.partID)) {
            try work.replaceContent(with: .standardWall([part, part], KeyTable()))
        }
        #expect(work.partIDs.isEmpty)
    }

    @Test
    func replaceContent_duplicateStrandID_throws() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))
        let strand = Strand<ScoreTime, Pitch>()
        let violin = Part(name: "Violin", strands: [strand])
        let viola = Part(name: "Viola", strands: [strand])

        #expect(throws: Work.Error.duplicateStrandID(strand.strandID)) {
            try work.replaceContent(with: .standardScore([violin, viola], TempoMap(), MeterTable(), KeyTable()))
        }
        #expect(work.partIDs.isEmpty)
    }

    @Test
    func replaceContent_lockedWork_throws() {
        var work = Work(content: .standardWall([], KeyTable()))
        let part = Part<WallTime, Pitch>(name: "Cello")

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.replaceContent(with: .standardWall([part], KeyTable()))
        }
        #expect(work.partCount == 0)
    }

    @Test
    func replaceContent_partWithNoStrands_throws() throws {
        var work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))
        let part = Part<ScoreTime, Pitch>(partID: PartID(), name: "Empty", strands: [])

        #expect(throws: Work.Error.partHasNoStrands(part.partID)) {
            try work.replaceContent(with: .standardScore([part], TempoMap(), MeterTable(), KeyTable()))
        }
    }

    @Test
    func setInstrumentChangeTime() throws {
        var work = Work()

        #expect(work.instrumentChangeTime == nil)
        #expect(Work.defaultInstrumentChangeTime == positiveSeconds(5))

        try work.setInstrumentChangeTime(positiveSeconds(8))
        #expect(work.instrumentChangeTime == positiveSeconds(8))

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.setInstrumentChangeTime(nil)
        }
    }

    @Test
    func setInterpretationRules() throws {
        var work = Work()

        try work.setInterpretationRules(ruledWorkRules())

        #expect(work.interpretationRules == ruledWorkRules())

        try work.setInterpretationRules(InterpretationRules())

        #expect(work.interpretationRules == nil)
    }

    @Test
    func setInterpretationRules_lockedWork() {
        var (work, _) = makeLockedWorkSB()

        #expect(throws: Work.Error.workIsLocked) {
            try work.setInterpretationRules(ruledWorkRules())
        }

        #expect(work.interpretationRules == nil)
    }

    @Test
    func setSMPTEStartTime() throws {
        var work = Work()
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps25))

        try work.setSMPTEStartTime(startTime)

        #expect(work.smpteStartTime == startTime)
    }

    @Test
    func setSMPTEStartTime_lockedWork_throws() throws {
        var work = Work()
        let startTime = try #require(SMPTETime(string: "01:00:00:00", frameRate: .fps25))

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.setSMPTEStartTime(startTime)
        }
        #expect(work.smpteStartTime == Work.defaultSMPTEStartTime)
    }

    @Test
    func setTargetGrade() throws {
        var work = Work()

        try work.setTargetGrade(.amateur)

        #expect(work.targetGrade == .amateur)
    }

    @Test
    func setTargetGrade_lockedWork_throws() throws {
        var work = Work()

        try work.setTargetGrade(.amateur)

        work.isLocked = true

        #expect(throws: Work.Error.workIsLocked) {
            try work.setTargetGrade(.professional)
        }

        #expect(work.targetGrade == .amateur)
    }

    @Test
    func smpteStartTime_decodesInvalidAsError() throws {
        let data = try JSONEncoder().encode(Work(name: "Cue"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["smpteStartTime"] = ["25", "01:00:00:99"]

        let badData = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: badData)
        }
    }

    @Test
    func smpteStartTime_default() {
        let startTime = Work().smpteStartTime

        #expect(startTime == Work.defaultSMPTEStartTime)
        #expect(startTime.frameRate == .fps25)
        #expect(startTime.description == "00:00:00:00")
    }

    @Test
    func smpteStartTime_duplicated() throws {
        let original = try Work(name: "Cue",
                                smpteStartTime: #require(SMPTETime(string: "01:00:00:00", frameRate: .fps25)))

        #expect(original.duplicated().smpteStartTime == original.smpteStartTime)
    }

    @Test
    func smpteStartTime_missingIsError() throws {
        let data = try JSONEncoder().encode(Work(name: "Cue"))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["smpteStartTime"] = nil

        let badData = try JSONSerialization.data(withJSONObject: object)

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(Work.self, from: badData)
        }
    }

    @Test
    func smpteStartTime_roundTrips() throws {
        var work = Work(name: "Cue", content: .standardWall([], KeyTable()))

        try work.setSMPTEStartTime(#require(SMPTETime(string: "01:00:00;02", frameRate: .fps2997Drop)))

        let decoded = try JSONDecoder().decode(Work.self, from: JSONEncoder().encode(work))

        #expect(decoded.smpteStartTime == work.smpteStartTime)
    }

    @Test
    func targetGrade_partOverrideWins() throws {
        var part = try renderingPart([WrittenNote(0, 1, "C4")])

        part.targetGrade = .amateur

        let work = Work(content: .standardScore([part], TempoMap(), MeterTable(), KeyTable()),
                        targetGrade: .professional)

        #expect(work.targetGrade(for: part.partID) == .amateur)
    }

    @Test
    func targetGrade_unknownPartIsNil() {
        #expect(Work().targetGrade(for: PartID()) == nil)
    }

    @Test
    func tempoMap_score() {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.tempoMap != nil)
    }

    @Test
    func tempoMap_wall() {
        let work = Work(content: .standardWall([], KeyTable()))

        #expect(work.tempoMap == nil)
    }

    @Test
    func timeBasis_score() {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.timeBasis == .score)
    }

    @Test
    func timeBasis_wall() {
        let work = Work(content: .standardWall([], KeyTable()))

        #expect(work.timeBasis == .wall)
    }

    @Test
    func wallTimeRange_score() {
        let work = Work(content: .standardScore([], TempoMap(), MeterTable(), KeyTable()))

        #expect(work.wallTimeRange == nil)
    }

    @Test
    func wallTimeRange_wall() {
        var noteTable = NoteTable<WallTime, Pitch>()

        noteTable.insert(attack: wallTime(250), duration: wallDuration(500), pitch: .c4)

        let work = Work(content: .standardWall([Part(name: "Flute", noteTable: noteTable)], KeyTable()))

        #expect(work.wallTimeRange == wallTime(250)...wallTime(750))
    }
}

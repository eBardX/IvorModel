// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkBodyTests {
}

// MARK: -

extension WorkBodyTests {
    @Test
    func existential_readsCountsAndNames() {
        var notes = NoteTable<ScoreTime, Frequency>()

        notes.insert(attack: 0, duration: 1, pitch: Frequency(440))
        notes.insert(attack: 1, duration: 1, pitch: Frequency(220))

        let violin = Part<ScoreTime, Frequency>(name: "Violin", noteTable: notes)
        let cello = Part<ScoreTime, Frequency>(name: "Cello")
        let body: any Work.Body = Work.ScoreBody(parts: [violin, cello])

        #expect(body.partCount == 2)
        #expect(body.noteCount == 2)
        #expect(body.partIDs == [violin.partID, cello.partID])
        #expect(body.partName(at: 1) == "Cello")
        #expect(body.pitchNotation == .absolute)
        #expect(body.timeBasis == .score)
    }

    @Test
    func pitchNotation_followsThePitchType() {
        #expect(Work.WallBody<Frequency>.pitchNotation == .absolute)
        #expect(Work.WallBody<NoteNumber>.pitchNotation == .keyboard)
        #expect(Work.WallBody<Pitch>.pitchNotation == .standard)
        #expect(Work.ScoreBody<Pitch>.timeBasis == .score)
        #expect(Work.WallBody<Pitch>.timeBasis == .wall)
    }

    @Test
    func work_editsTheBodyInPlace() throws {
        var work = Work(content: .standardWall([], KeyTable()))
        let first = try work.addPart(name: "Flute")
        let second = try work.addPart(name: "Oboe")

        try work.shiftPart(second, to: 0)

        #expect(work.content.body.partIDs == [second, first])
        #expect(work.content.body is Work.WallBody<Pitch>)
    }
}

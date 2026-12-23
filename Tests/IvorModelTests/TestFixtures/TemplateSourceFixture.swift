// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers

//
// A work for template sources (see `work(leftAttack:)`), and lookups into it.
//
// The piano has a right hand (E4 at 0, G4 at 3, a beat each) and a left hand (C3 at
// `leftAttack`, two beats, with its own dynamic map at f); the piano's own dynamic is p, and its
// instrument an oboe. The flute has a C5 at 0.
//
enum TemplateSourceFixture {

    // MARK: Internal Type Methods

    static func hands(_ work: Work) -> (StrandID, StrandID) {
        let strandIDs = piano(work).strandIDs

        return (strandIDs[0], strandIDs[1])
    }

    static func piano(_ work: Work) -> Part<ScoreTime, Pitch> {
        // swiftlint:disable:next force_unwrapping
        work.part(pianoID(work), as: Part<ScoreTime, Pitch>.self)!
    }

    static func pianoID(_ work: Work) -> PartID {
        work.partIDs[0]
    }

    static func pitches(of template: Template) throws -> Set<Pitch> {
        guard case let .standardScore(model) = template.content
        else { throw Template.Error.incompatibleOptions }

        return Set(model.vocabulary.pitches.keys)
    }

    static func work(leftAttack: Number = 1) -> Work {
        var rightNotes = NoteTable<ScoreTime, Pitch>()
        var leftNotes = NoteTable<ScoreTime, Pitch>()
        var fluteNotes = NoteTable<ScoreTime, Pitch>()
        var leftDynamics = DynamicMap<ScoreTime>()
        var pianoDynamics = DynamicMap<ScoreTime>()
        var instruments = InstrumentTable<ScoreTime>()

        rightNotes.insert(attack: scoreTime(0), duration: scoreDuration(1), pitch: .e4)
        rightNotes.insert(attack: scoreTime(3), duration: scoreDuration(1), pitch: .g4)
        leftNotes.insert(attack: scoreTime(leftAttack), duration: scoreDuration(2), pitch: .c3)
        fluteNotes.insert(attack: scoreTime(0), duration: scoreDuration(1), pitch: .c5)
        leftDynamics.insert(time: .zero, dynamic: .f)
        pianoDynamics.insert(time: .zero, dynamic: .p)
        instruments.insert(time: .zero, instrumentID: Fixtures.oboe)

        let piano = Part(name: "Piano",
                         strands: [Strand(name: "RH", noteTable: rightNotes),
                                   Strand(name: "LH", noteTable: leftNotes, dynamicMap: leftDynamics)],
                         dynamicMap: pianoDynamics,
                         instrumentTable: instruments)

        return Work(name: "Duet",
                    content: .standardScore([piano, Part(name: "Flute", noteTable: fluteNotes)],
                                            TempoMap(),
                                            MeterTable(),
                                            KeyTable()),
                    instruments: Fixtures.instruments,
                    defaultInstrumentID: Fixtures.vanilla)
    }
}

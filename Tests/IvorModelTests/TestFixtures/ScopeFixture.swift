// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers

//
// A work for scopes and the table rule (see `work()`), and lookups into it.
//
enum ScopeFixture {

    // MARK: Internal Type Methods

    static func fluteID(_ work: Work) -> PartID {
        work.partIDs[1]
    }

    static func hands(_ work: Work) -> (StrandID, StrandID) {
        let strandIDs = piano(work).strandIDs

        return (strandIDs[0], strandIDs[1])
    }

    static func piano(_ work: Work) -> Part<ScoreTime, Pitch> {
        // swiftlint:disable:next force_unwrapping
        work.part(work.partIDs[0], as: Part<ScoreTime, Pitch>.self)!
    }

    static func pianoID(_ work: Work) -> PartID {
        work.partIDs[0]
    }

    //
    // The start pitches of the notes `scope` names, in pitch order.
    //
    static func pitches(_ work: Work,
                        _ scope: Work.Scope) throws -> [Pitch] {
        let resolution = try scope.resolved(in: work.content.body)
        guard case let .standardScore(parts, _, _, _) = work.content.cases
        else { throw Work.Error.timeBasisMismatch(expected: .score) }

        return parts.flatMap { part -> [Pitch] in
            guard let selection = resolution.selections[part.partID]
            else { return [] }

            let plan = part.carryPlan(for: selection, applyTo: [], alsoCarry: [])

            return zip(part.strands, plan.strandSelections).flatMap { strand, strandSelection -> [Pitch] in
                guard let strandSelection
                else { return [] }

                return strand.noteTable.filter { strandSelection.noteIDs?.contains($0.noteID) ?? true }.map(\.startPitch)
            }
        }.sorted()
    }

    //
    // A piano and a flute. The piano's right hand (E4 at 0, G4 at 1) uses the part's dynamic
    // map (p at 0); its left hand (C3 at 1) has its own (f at 1). The piano has a sustain press
    // from 0 to 2 and a pan entry at 0. The flute plays C5 from 0 to 2. The tempo map has
    // entries at 0 and 2.
    //
    static func work() -> Work {
        var rightHand = NoteTable<ScoreTime, Pitch>()
        var leftHand = NoteTable<ScoreTime, Pitch>()
        var partDynamics = DynamicMap<ScoreTime>()
        var leftDynamics = DynamicMap<ScoreTime>()
        var sustain = PedalTable<ScoreTime>()
        var fluteNotes = NoteTable<ScoreTime, Pitch>()
        var tempoMap = TempoMap()

        rightHand.insert(attack: 0, duration: 1, pitch: .e4)
        rightHand.insert(attack: 1, duration: 1, pitch: .g4)
        leftHand.insert(attack: 1, duration: 1, pitch: .c3)
        partDynamics.insert(time: 0, dynamic: .p)
        leftDynamics.insert(time: 1, dynamic: .f)
        sustain.insert(time: 0, level: .down)
        sustain.insert(time: 2, level: .up)
        fluteNotes.insert(attack: 0, duration: 2, pitch: .c5)
        tempoMap.insert(scoreTime: 0, tempo: .default)
        tempoMap.insert(scoreTime: 2, tempo: .default)

        var piano = Part(name: "Piano",
                         strands: [Strand(name: "RH", noteTable: rightHand),
                                   Strand(name: "LH", noteTable: leftHand, dynamicMap: leftDynamics)],
                         dynamicMap: partDynamics)

        piano.pedals[.sustain] = sustain
        piano.panMap.insert(time: 0, pan: .center)

        return Work(content: .standardScore([piano, Part(name: "Flute", noteTable: fluteNotes)],
                                            tempoMap,
                                            MeterTable(),
                                            KeyTable()))
    }
}

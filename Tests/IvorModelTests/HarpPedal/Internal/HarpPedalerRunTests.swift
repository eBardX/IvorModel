// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalerRunTests {
}

// MARK: -

extension HarpPedalerRunTests {
    @Test
    func init_storesItsValues() {
        let noteIDs = [NoteID(), NoteID()]
        let pitchClass = PitchClass(letter: .f, accidental: .sharp)
        var run = HarpPedaler<ScoreTime>.Run(pitchClass: pitchClass,
                                             time: 1,
                                             noteIDs: [noteIDs[0]])

        run.noteIDs.append(noteIDs[1])

        #expect(run.noteIDs == noteIDs)
        #expect(run.pitchClass == pitchClass)
        #expect(run.time == 1)
    }
}

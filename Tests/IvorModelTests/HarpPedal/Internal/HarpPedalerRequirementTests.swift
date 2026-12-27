// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct HarpPedalerRequirementTests {
}

// MARK: -

extension HarpPedalerRequirementTests {
    @Test
    func init_storesItsValues() {
        let noteID = NoteID()
        let requirement = HarpPedaler<ScoreTime>.Requirement(noteID: noteID,
                                                             positions: [.c: .sharp, .d: .natural],
                                                             time: 1)

        #expect(requirement.noteID == noteID)
        #expect(requirement.positions == [.c: .sharp, .d: .natural])
        #expect(requirement.time == 1)
    }
}

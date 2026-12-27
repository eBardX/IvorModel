// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct ArrayHarpPedalingTests {
}

// MARK: -

extension ArrayHarpPedalingTests {
    @Test
    func needing_isInTimeOrder() {
        let noteIDs = [NoteID(), NoteID(), NoteID()]
        let requirements = [HarpPedaler<ScoreTime>.Requirement(noteID: noteIDs[0], positions: [.c: .sharp], time: 2),
                            HarpPedaler<ScoreTime>.Requirement(noteID: noteIDs[1], positions: [.c: .natural], time: 0),
                            HarpPedaler<ScoreTime>.Requirement(noteID: noteIDs[2], positions: [.c: .flat], time: 1)]
        let needing = requirements.needing(.c)

        #expect(needing.map(\.noteID) == [noteIDs[1], noteIDs[2], noteIDs[0]])
        #expect(needing.map(\.position) == [.natural, .flat, .sharp])
        #expect(needing.map(\.time) == [0, 1, 2])
    }

    @Test
    func needing_leavesOutOtherLetters() {
        let noteID = NoteID()
        let requirements = [HarpPedaler<ScoreTime>.Requirement(noteID: NoteID(), positions: [.d: .sharp], time: 0),
                            HarpPedaler<ScoreTime>.Requirement(noteID: noteID, positions: [.c: .natural, .d: .natural], time: 1)]

        #expect(requirements.needing(.c).map(\.noteID) == [noteID])
        #expect(requirements.needing(.g).isEmpty)
    }

    @Test
    func needing_sameTime_keepsTheOrder() {
        let noteIDs = (0..<8).map { _ in NoteID() }
        let requirements = noteIDs.map { HarpPedaler<ScoreTime>.Requirement(noteID: $0, positions: [.c: .sharp], time: 1) }

        #expect(requirements.needing(.c).map(\.noteID) == noteIDs)
    }
}

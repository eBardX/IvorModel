// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct NoteTableGraceExecutionTests {
}

// MARK: -

extension NoteTableGraceExecutionTests {
    typealias Execution = ScoreNotes.GraceExecution

    @Test
    func codable_omitsNilFields() throws {
        #expect(try encodedJSON(Execution()) == "{}")
        #expect(try codingRoundTrip(Execution(fromPrevious: .share(proportion(1, 4)))) == Execution(fromPrevious: .share(proportion(1, 4))))
    }

    @Test
    func codable_placement() throws {
        let execution = Execution(placement: .beforeBeat)

        #expect(try codingRoundTrip(execution) == execution)
    }

    @Test
    func hasAmounts() {
        #expect(!Execution().hasAmounts)
        #expect(!Execution(placement: .onBeat).hasAmounts)
        #expect(Execution(fromMain: .share(proportion(1, 2))).hasAmounts)
        #expect(Execution(fromPrevious: .share(proportion(1, 2))).hasAmounts)
    }

    @Test
    func hashable() {
        #expect(Set([Execution(), Execution(), Execution(fromMain: .share(proportion(1, 2)))]).count == 2)
    }

    @Test
    func isEmpty() {
        #expect(Execution().isEmpty)
        #expect(!Execution(fromMain: .share(proportion(1, 2))).isEmpty)
        #expect(!Execution(placement: .onBeat).isEmpty)
    }

    @Test
    func scaled() {
        let execution = Execution(fromPrevious: .share(proportion(1, 4)),
                                  fromMain: .duration(positiveDur(1, 8)))

        #expect(execution.scaled(by: 2) == Execution(fromPrevious: .share(proportion(1, 4)),
                                                     fromMain: .duration(positiveDur(1, 4))))
        #expect(execution.scaled(by: 0) == nil)
    }

    @Test
    func scaled_keepsThePlacement() {
        #expect(Execution(placement: .beforeBeat).scaled(by: 2) == Execution(placement: .beforeBeat))
    }

    @Test
    func scaled_unscalableFromPreviousReturnsNil() {
        let execution = Execution(fromPrevious: .duration(positiveDur(1, 8)),
                                  fromMain: .share(proportion(1, 4)))

        #expect(execution.scaled(by: 0) == nil)
    }
}

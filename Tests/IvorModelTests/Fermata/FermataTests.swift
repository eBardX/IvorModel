// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct FermataTests {
}

// MARK: -

extension FermataTests {
    @Test
    func codable_rejectsUnknownShape() {
        #expect(throws: DecodingError.self) {
            try decodeJSON(Fermata<ScoreTime>.self, #"{"shape":"inverted"}"#)
        }
    }

    @Test
    func codable_roundTrip() throws {
        let fermata = Fermata<ScoreTime>(shape: .long,
                                         execution: FermataExecution(hold: .stretch(FermataStretch(3))))

        #expect(try codingRoundTrip(fermata) == fermata)
        #expect(try encodedJSON(Fermata<ScoreTime>()) == #"{"shape":"normal"}"#)
    }

    @Test
    func hashable() {
        #expect(Set([Fermata<ScoreTime>(), Fermata<ScoreTime>(), Fermata<ScoreTime>(shape: .short)]).count == 2)
    }

    @Test
    func init_defaultsToANormalSignWithNoExecution() {
        #expect(Fermata<ScoreTime>().shape == .normal)
        #expect(Fermata<ScoreTime>().execution == nil)
    }

    @Test
    func scaled() {
        let fermata = Fermata<ScoreTime>(execution: FermataExecution(hold: .added(positiveDur(1, 4))))

        #expect(fermata.scaled(by: 2) == Fermata(execution: FermataExecution(hold: .added(positiveDur(1, 2)))))
        #expect(fermata.scaled(by: 0) == nil)
        #expect(Fermata<ScoreTime>(shape: .short).scaled(by: 0) == Fermata(shape: .short))
    }
}

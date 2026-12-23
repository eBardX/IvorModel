// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers

struct MarkTests {
}

// MARK: -

extension MarkTests {
    private typealias ScoreMark = Mark<ScoreTime>

    @Test
    func codable_caesura() throws {
        #expect(try encodedJSON(ScoreMark.caesura(nil)) == #"{"caesura":true}"#)

        let withPause = ScoreMark.caesura(CaesuraExecution(pause: .seconds(positiveSeconds(1))))

        #expect(try codingRoundTrip(withPause) == withPause)
        #expect(try codingRoundTrip(ScoreMark.caesura(nil)) == .caesura(nil))
    }

    @Test
    func codable_fermata() throws {
        let mark = ScoreMark.fermata(Fermata(shape: .long), span: positiveDur(1, 4))
        let json = try "{\"fermata\":[" + encodedJSON(Fermata<ScoreTime>(shape: .long)) + "," + encodedJSON(positiveDur(1, 4)) + "]}"

        #expect(try encodedJSON(mark) == json)
        #expect(try codingRoundTrip(mark) == mark)
    }

    @Test
    func codable_rejects() throws {
        let zeroSpan = try "{\"fermata\":[" + encodedJSON(Fermata<ScoreTime>()) + "," + encodedJSON(scoreDuration(0)) + "]}"

        for json in [#"{"caesura":false}"#, #"{"breath":true}"#, #"{}"#, zeroSpan] {
            #expect(throws: DecodingError.self) {
                try decodeJSON(ScoreMark.self, json)
            }
        }
    }

    @Test
    func scaled() {
        let fermata = ScoreMark.fermata(Fermata(execution: FermataExecution(hold: .added(positiveDur(1, 8)))),
                                        span: positiveDur(1, 4))

        #expect(fermata.scaled(by: 2) == .fermata(Fermata(execution: FermataExecution(hold: .added(positiveDur(1, 4)))),
                                                  span: positiveDur(1, 2)))
        #expect(fermata.scaled(by: 0) == nil)

        let caesura = ScoreMark.caesura(CaesuraExecution(pause: .added(positiveDur(1, 8))))

        #expect(caesura.scaled(by: 2) == .caesura(CaesuraExecution(pause: .added(positiveDur(1, 4)))))
        #expect(ScoreMark.caesura(nil).scaled(by: 0) == .caesura(nil))
    }

    @Test
    func span() {
        #expect(ScoreMark.caesura(nil).span == nil)
        #expect(ScoreMark.fermata(Fermata(), span: positiveDur(1, 4)).span == scoreDuration(frac(1, 4)))
    }

    @Test
    func withSpan() {
        #expect(ScoreMark.fermata(Fermata(), span: positiveDur(1, 4)).withSpan(positiveDur(1)) == .fermata(Fermata(), span: positiveDur(1)))
        #expect(ScoreMark.caesura(nil).withSpan(positiveDur(1)) == .caesura(nil))
    }
}

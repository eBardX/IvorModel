// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct TempoMapSlowingTests {
}

// MARK: -

extension TempoMapSlowingTests {
    @Test
    func slowed_endInsideARamp_arrivesAtTheRampTempo() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 0, tempo: Tempo(60))
        tempoMap.insert(scoreTime: 4, tempo: Tempo(120))

        let slowed = tempoMap.slowed(from: 1, to: 2, by: frac(1, 2))
        let atEnd = slowed.filter { $0.scoreTime == 2 }.map(\.tempo.numberValue)

        #expect(atEnd == [Tempo(60).numberValue * frac(5, 8),
                          Tempo(60).numberValue * frac(5, 4)])
    }

    @Test
    func slowed_entryAtTheEnd_followsTheStepBack() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 0, tempo: Tempo(60))
        tempoMap.insert(scoreTime: 2, tempo: Tempo(90))

        let slowed = tempoMap.slowed(from: 1, to: 2, by: frac(1, 2))

        #expect(slowed.filter { $0.scoreTime == 2 }.map(\.tempo) == [Tempo(45), Tempo(90)])
        #expect(slowed[scoreTime(3)] == Tempo(90))
    }

    @Test
    func slowed_keepsEntriesAfterTheEnd() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 3, tempo: Tempo(90))

        let slowed = tempoMap.slowed(from: 1, to: 2, by: frac(1, 2))

        #expect(slowed.map(\.scoreTime).last == 3)
        #expect(slowed.map(\.tempo).last == Tempo(90))
        #expect(slowed[scoreTime(4)] == Tempo(90))
    }

    @Test
    func slowed_scalesEntriesInsideTheSpan() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 0, tempo: Tempo(60))
        tempoMap.insert(scoreTime: scoreTime(frac(3, 2)), tempo: Tempo(120))
        tempoMap.insert(scoreTime: scoreTime(frac(3, 2)), tempo: Tempo(120))

        let slowed = tempoMap.slowed(from: 1, to: 2, by: frac(1, 2))

        #expect(slowed[scoreTime(frac(7, 4))].numberValue == Tempo(60).numberValue)
        #expect(slowed[scoreTime(3)] == Tempo(120))
    }

    @Test
    func slowed_stepsDownAtTheStartAndBackAtTheEnd() {
        let slowed = TempoMap(defaultTempo: Tempo(60)).slowed(from: 1, to: 2, by: frac(1, 2))

        #expect(slowed.map(\.tempo) == [Tempo(60), Tempo(30), Tempo(30), Tempo(60)])
        #expect(slowed.map(\.scoreTime) == [1, 1, 2, 2])
        #expect(slowed[scoreTime(frac(1, 2))] == Tempo(60))
        #expect(slowed[scoreTime(frac(3, 2))] == Tempo(30))
        #expect(slowed[scoreTime(3)] == Tempo(60))
    }
}

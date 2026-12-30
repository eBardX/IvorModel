// © 2026 John Gary Pusey (see LICENSE.md)

import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct WorkRetimeTests {
}

// MARK: -

extension WorkRetimeTests {
    @Test
    func retimed_keyTableMovesEachEntry() throws {
        let keyTable = try makeKeyTable([(0, 0), (2, -1)])
        let retimed = Work.retimed(keyTable) { position, isRelease in
            TimelineOperation.insert(at: 1, length: 1).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.map(\.time) == [0, 3])
        #expect(retimed.map(\.entryID) == keyTable.map(\.entryID))
    }

    @Test
    func retimed_meterTableKeepsEachPulse() throws {
        var meterTable = try makePulsedMeterTable("7/8", Fixtures.pulse223)

        try meterTable.insert(scoreTime: scoreTime(frac(7, 8)), meter: meter("7/8"), customPulse: Fixtures.pulse322)

        let retimed = Work.retimed(meterTable) { position, _ in position + 1 }

        #expect(retimed.map(\.scoreTime) == [0, scoreTime(frac(15, 8))])
        #expect(retimed.map(\.customPulse) == [Fixtures.pulse223, Fixtures.pulse322])
    }

    @Test
    func retimed_meterTableKeepsTheEntryAtZeroAndThePickup() throws {
        let meterTable = try makeMeterTable([(0, "3/4"), (frac(3, 4), "2/4")], pickup: frac(1, 4))
        let retimed = Work.retimed(meterTable) { position, _ in position + 1 }

        #expect(retimed.map(\.scoreTime) == [0, scoreTime(frac(7, 4))])
        #expect(retimed.pickup == meterTable.pickup)
    }

    @Test
    func retimed_movesHarpPedals() throws {
        var part = try twoNotePart()

        part.harpPedals.insert(time: 0, pedals: .allNatural)
        part.harpPedals.insert(time: scoreTime(frac(1, 2)), pedals: HarpPedalFixture.fSharp)

        let retimed = Work.retimed(part) { position, isRelease in
            TimelineOperation.insert(at: frac(1, 2), length: frac(1, 2)).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.harpPedals.map(\.time) == [0, 1])
        #expect(retimed.harpPedals.map(\.entryID) == part.harpPedals.map(\.entryID))
    }

    @Test
    func retimed_partKeepsANoteItsMapWouldReverse() throws {
        let part = try twoNotePart()
        let retimed = Work.retimed(part) { position, isRelease in
            isRelease ? 0 : position
        }

        #expect(retimed.strands[0].noteTable.map(\.attack) == part.strands[0].noteTable.map(\.attack))
        #expect(retimed.strands[0].noteTable.map(\.duration) == part.strands[0].noteTable.map(\.duration))
    }

    @Test
    func retimed_partMovesItsMapsAndMarks() throws {
        var part = try twoNotePart()

        part.dynamicMap.insert(time: scoreTime(frac(1, 2)), dynamic: .ff)
        part.markTable.insert(time: scoreTime(frac(1, 2)), mark: .caesura(nil))

        let retimed = Work.retimed(part) { position, isRelease in
            TimelineOperation.insert(at: frac(1, 2), length: frac(1, 2)).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.strands[0].noteTable.map(\.attack) == [0, 1])
        #expect(retimed.strands[0].noteTable.map(\.duration) == [scoreDuration(frac(1, 2)), scoreDuration(frac(1, 2))])
        #expect(retimed.dynamicMap.map(\.time) == [1])
        #expect(retimed.markTable.map(\.time) == [1])
    }

    @Test
    func retimed_partMovesItsPanMap() throws {
        var part = try twoNotePart()

        part.panMap.insert(time: scoreTime(frac(1, 2)), pan: Pan(horizontal: 30))

        let retimed = Work.retimed(part) { position, isRelease in
            TimelineOperation.insert(at: frac(1, 2), length: frac(1, 2)).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.panMap.map(\.time) == [1])
        #expect(retimed.panMap.map(\.entryID) == part.panMap.map(\.entryID))
        #expect(retimed.panMap.map(\.pan) == [Pan(horizontal: 30)])
    }

    @Test
    func retimed_partNoteAcrossAnInsertionLengthens() throws {
        let part = try renderingPart([WrittenNote(0, 2, .c4)])
        let retimed = Work.retimed(part) { position, isRelease in
            TimelineOperation.insert(at: 1, length: 1).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.strands[0].noteTable.map(\.duration) == [scoreDuration(3)])
        #expect(retimed.strands[0].noteTable.map(\.noteID) == part.strands[0].noteTable.map(\.noteID))
    }

    @Test
    func retimed_tempoMapKeepsAnEntryMappedBeforeZero() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 1, tempo: Tempo(90))

        let retimed = Work.retimed(tempoMap) { position, _ in position - 2 }

        #expect(retimed.map(\.scoreTime) == [1])
        #expect(retimed.map(\.tempo) == [Tempo(90)])
    }

    @Test
    func retimed_tempoMapMovesEachEntryInOrder() {
        var tempoMap = TempoMap(defaultTempo: Tempo(60))

        tempoMap.insert(scoreTime: 1, tempo: Tempo(60))
        tempoMap.insert(scoreTime: 1, tempo: Tempo(30))

        let retimed = Work.retimed(tempoMap) { position, _ in position * 2 }

        #expect(retimed.map(\.scoreTime) == [2, 2])
        #expect(retimed.map(\.tempo) == [Tempo(60), Tempo(30)])
        #expect(retimed.defaultTempo == tempoMap.defaultTempo)
    }

    @Test
    func retimed_wallKeyTableMovesEachEntry() throws {
        let keyTable = try makeWallKeyTable([(0, 0), (2_000, -1)])
        let retimed = Work.retimed(keyTable) { position, isRelease in
            TimelineOperation.insert(at: 1, length: 1).mapped(position, isRelease: isRelease)
        }

        #expect(retimed.map(\.time) == [wallTime(0), wallTime(3_000)])
        #expect(retimed.map(\.entryID) == keyTable.map(\.entryID))
    }
}

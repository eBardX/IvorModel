// © 2025–2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct DynamicMapInternalTests {
}

// MARK: -

extension DynamicMapInternalTests {
    @Test
    func deduplicated_empty() {
        #expect(DynamicMap<ScoreTime>.deduplicated([]).isEmpty)
    }

    @Test
    func deduplicated_keepsFirstOccurrence() {
        let first = DynamicMap<ScoreTime>.StoredEntry(time: 1, dynamic: .f, extras: nil)
        let duplicate = DynamicMap<ScoreTime>.StoredEntry(time: 1, dynamic: .f, extras: nil)
        let distinct = DynamicMap<ScoreTime>.StoredEntry(time: 2, dynamic: .p, extras: nil)
        let result = DynamicMap<ScoreTime>.deduplicated([first, duplicate, distinct])

        #expect(result.count == 2)
        #expect(result[0].entryID == first.entryID)
        #expect(result[1].entryID == distinct.entryID)
    }

    @Test
    func firstIndex_entryID_found() throws {
        var map = DynamicMap<ScoreTime>()
        var foundEntryID: EntryID?

        map.insert(time: 1, dynamic: .f)

        for entry in map {
            foundEntryID = entry.entryID
        }

        #expect(try map.firstIndex(entryID: #require(foundEntryID)) == 0)
    }

    @Test
    func firstIndex_entryID_notFound() {
        let map = DynamicMap<ScoreTime>()
        let position = map.firstIndex(entryID: EntryID())

        #expect(position == nil)
    }

    @Test
    func firstIndex_found() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1, dynamic: .f)
        map.insert(time: 2, dynamic: .p)

        #expect(map.firstIndex(time: 2, dynamic: .p, extras: nil) == 1)
    }

    @Test
    func firstIndex_notFound() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1, dynamic: .f)

        let index = map.firstIndex(time: 2, dynamic: .p, extras: nil)

        #expect(index == nil)
    }

    @Test
    func hasExtras_withExtras() {
        let entries = [DynamicMap<ScoreTime>.StoredEntry(time: 1,
                                                         dynamic: .f,
                                                         extras: Extras(elements: [Extra(name: "accent")]))]

        #expect(DynamicMap<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func hasExtras_withoutExtras() {
        let entries = [DynamicMap<ScoreTime>.StoredEntry(time: 1, dynamic: .f, extras: nil)]

        #expect(!DynamicMap<ScoreTime>.hasExtras(in: entries))
    }

    @Test
    func insertionIndex_empty() {
        let map = DynamicMap<ScoreTime>()

        #expect(map.insertionIndex(for: 1) == 0)
    }

    @Test
    func insertionIndex_middle() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 1, dynamic: .f)
        map.insert(time: 3, dynamic: .p)

        #expect(map.insertionIndex(for: 2) == 1)
    }

    @Test
    func trimmed_cutsARampAtBothEdges() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .pp)
        map.insert(time: 8, dynamic: .ff)

        let trimmed = map.trimmed(to: 2...6)

        #expect(trimmed.map(\.time) == [2, 6])
        #expect(trimmed[2 as ScoreTime] == map[2 as ScoreTime])
        #expect(trimmed[4 as ScoreTime] == map[4 as ScoreTime])
        #expect(trimmed[6 as ScoreTime] == map[6 as ScoreTime])
    }

    @Test
    func trimmed_cuttingAFallingRampUnderWay_startsAFreshOne() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .ff)
        map.insert(time: 8, dynamic: .pp)

        let trimmed = map.trimmed(to: 4...8)

        #expect(trimmed.map(\.time) == [4, 8])
        #expect(trimmed[4 as ScoreTime] == map[4 as ScoreTime])
        #expect(trimmed[8 as ScoreTime] == .pp)
        #expect(trimmed[6 as ScoreTime] > map[6 as ScoreTime])
    }

    @Test(arguments: [(Dynamic.pp, Dynamic.ff, [0...3, 3...8, 2...6]),
                      (Fixtures.silence, .f, [0...3, 3...8, 2...6]),
                      (.ff, .pp, [0...3, 0...6]),
                      (.f, Fixtures.silence, [0...3, 0...6])] as [(Dynamic, Dynamic, [ClosedRange<ScoreTime>])])
    func trimmed_cuttingARamp_leavesEveryLevelOnIt(start: Dynamic,
                                                   end: Dynamic,
                                                   pieces: [ClosedRange<ScoreTime>]) {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: start)
        map.insert(time: 8, dynamic: end)

        for piece in pieces {
            let trimmed = map.trimmed(to: piece)

            for step in 0...32 {
                let time = ScoreTime(Number(numerator: step, denominator: 4))

                if piece.contains(time) {
                    #expect(abs(trimmed[time].doubleValue - map[time].doubleValue) < 1e-9)
                }
            }
        }
    }

    @Test
    func trimmed_empty_staysEmpty() {
        #expect(DynamicMap<ScoreTime>().trimmed(to: 1...2).isEmpty)
    }

    @Test
    func trimmed_keepsEntriesAtTheEdgesAsTheyAre() {
        let extras = Extras(elements: [Extra(name: "tag")])
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .ff)
        map.insert(time: 1, dynamic: .p, extras: extras)
        map.insert(time: 1, dynamic: .f)
        map.insert(time: 3, dynamic: .mp)
        map.insert(time: 4, dynamic: .ff)

        let trimmed = map.trimmed(to: 1...3)

        #expect(trimmed.map(\.time) == [1, 1, 3])
        #expect(trimmed.map(\.dynamic) == [.p, .f, .mp])
        #expect(trimmed.first?.extras == extras)
        #expect(trimmed.hasExtras)
    }

    @Test
    func trimmed_levelInForce_isEnteredAtTheStartOnly() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 0, dynamic: .f, extras: Extras(elements: [Extra(name: "tag")]))

        let after = map.trimmed(to: 1...2)

        #expect(after.map(\.time) == [1])
        #expect(after.map(\.dynamic) == [.f])
        #expect(!after.hasExtras)

        map.insert(time: 4, dynamic: .f)

        #expect(map.trimmed(to: 1...2).map(\.time) == [1])
    }

    @Test
    func trimmed_spanBeforeTheFirstEntry_takesItsLevel() {
        var map = DynamicMap<ScoreTime>()

        map.insert(time: 4, dynamic: .f)
        map.insert(time: 6, dynamic: .p)

        let before = map.trimmed(to: 1...2)

        #expect(before.map(\.time) == [1])
        #expect(before.map(\.dynamic) == [.f])

        //
        // The first entry's level is in force before it, so nothing is needed at the start.
        //
        #expect(map.trimmed(to: 1...4).map(\.time) == [4])
    }
}

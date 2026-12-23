// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import Testing
import XestiNumbers
import XestiTools

struct InstrumentTableEntryTests {
}

// MARK: -

extension InstrumentTableEntryTests {
    @Test
    func collection_yieldsInsertedEntry() throws {
        var map = InstrumentTable<ScoreTime>()

        let (entryID, _) = map.insert(time: 2,
                                      instrumentID: Fixtures.oboe,
                                      extras: makeChannelExtras(3))

        let entry = try #require(map.first)

        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(3))
        #expect(entry.instrumentID == Fixtures.oboe)
        #expect(entry.time == 2)
    }

    @Test
    func equality() {
        let stored = InstrumentTable<ScoreTime>.StoredEntry(time: 1,
                                                            instrumentID: Fixtures.oboe,
                                                            extras: nil)

        #expect(InstrumentTable<ScoreTime>.Entry(stored) == InstrumentTable<ScoreTime>.Entry(stored)) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality_differentEntryID() {
        let stored1 = InstrumentTable<ScoreTime>.StoredEntry(time: 1,
                                                             instrumentID: Fixtures.oboe,
                                                             extras: nil)
        let stored2 = InstrumentTable<ScoreTime>.StoredEntry(time: 1,
                                                             instrumentID: Fixtures.oboe,
                                                             extras: nil)

        #expect(InstrumentTable<ScoreTime>.Entry(stored1) != InstrumentTable<ScoreTime>.Entry(stored2))
    }

    @Test
    func init_copiesStoredEntry() {
        let entryID = EntryID()
        let stored = InstrumentTable<ScoreTime>.StoredEntry(entryID: entryID,
                                                            time: 3,
                                                            instrumentID: Fixtures.flute,
                                                            extras: makeChannelExtras(1))
        let entry = InstrumentTable<ScoreTime>.Entry(stored)

        #expect(entry.entryID == entryID)
        #expect(entry.extras == makeChannelExtras(1))
        #expect(entry.instrumentID == Fixtures.flute)
        #expect(entry.time == 3)
    }

    @Test
    func init_withoutExtras_hasNilExtras() {
        let stored = InstrumentTable<ScoreTime>.StoredEntry(time: 0,
                                                            instrumentID: Fixtures.oboe,
                                                            extras: nil)

        #expect(InstrumentTable<ScoreTime>.Entry(stored).extras == nil)
    }
}

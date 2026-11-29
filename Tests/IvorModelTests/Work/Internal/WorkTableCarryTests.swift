// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct WorkTableCarryTests {
}

// MARK: -

extension WorkTableCarryTests {
    @Test
    func apply_all_passesNil() {
        var calls: [Set<EntryID>?] = []

        Work.TableCarry.apply(.all, to: &calls) { table, entryIDs in table.append(entryIDs) }

        #expect(calls == [nil])
    }

    @Test
    func apply_entries_passesThem() {
        let entryIDs: Set<EntryID> = [EntryID(), EntryID()]
        var calls: [Set<EntryID>?] = []

        Work.TableCarry.apply(.entries(entryIDs), to: &calls) { table, entryIDs in table.append(entryIDs) }

        #expect(calls == [entryIDs])
    }

    @Test
    func apply_none_neverCallsTheTransform() {
        var calls: [Set<EntryID>?] = []

        Work.TableCarry.apply(.none, to: &calls) { table, entryIDs in table.append(entryIDs) }

        #expect(calls.isEmpty)
    }

    @Test
    func apply_rethrowsTheTransformsError() {
        var table = 0

        #expect(throws: Work.Error.workIsLocked) {
            try Work.TableCarry.apply(.all, to: &table) { _, _ throws(Work.Error) in throw .workIsLocked }
        }
    }

    @Test
    func equality() {
        let entryID = EntryID()

        #expect(Work.TableCarry.entries([entryID]) == .entries([entryID]))
        #expect(Work.TableCarry.entries([]) != .none)
        #expect(Work.TableCarry.all != .none)
    }
}

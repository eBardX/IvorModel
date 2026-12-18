// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias InstrumentTransform = (inout InstrumentTable<TimeType>, Set<EntryID>?) throws(InstrumentTable<TimeType>.Error) -> Void
}

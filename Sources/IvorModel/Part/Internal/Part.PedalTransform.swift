// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias PedalTransform = (inout PedalTable<TimeType>, Set<EntryID>?) throws(PedalTable<TimeType>.Error) -> Void
}

// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias MarkTransform = (inout MarkTable<TimeType>, Set<EntryID>?) throws(MarkTable<TimeType>.Error) -> Void
}

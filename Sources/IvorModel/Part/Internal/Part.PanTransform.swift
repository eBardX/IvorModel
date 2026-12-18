// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias PanTransform = (inout PanMap<TimeType>, Set<EntryID>?) throws(PanMap<TimeType>.Error) -> Void
}

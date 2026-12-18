// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias DynamicTransform = (inout DynamicMap<TimeType>, Set<EntryID>?) throws(DynamicMap<TimeType>.Error) -> Void
}

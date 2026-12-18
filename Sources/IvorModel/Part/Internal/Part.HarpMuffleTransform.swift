// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias HarpMuffleTransform = (inout HarpMuffleTable<TimeType>, Set<EntryID>?) throws(HarpMuffleTable<TimeType>.Error) -> Void
}

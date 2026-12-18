// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias HarpPedalTransform = (inout HarpPedalTable<TimeType>, Set<EntryID>?) throws(HarpPedalTable<TimeType>.Error) -> Void
}

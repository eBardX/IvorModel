// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Type Aliases

    internal typealias NoteTransform = (inout NoteTable<TimeType, PitchType>, Set<NoteID>?) throws(NoteTable<TimeType, PitchType>.Error) -> Void
}

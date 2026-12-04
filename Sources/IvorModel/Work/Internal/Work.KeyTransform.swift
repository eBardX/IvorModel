// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming

extension Work {

    // MARK: Internal Type Aliases

    //
    // Shorthand for a key-table transform closure, used only to keep
    // `carried(keyTable:applyTo:kind:transform:)`'s own signature below a manageable line length.
    //
    internal typealias KeyTransform<T: TimeProtocol> = (inout KeyTable<T>) throws(KeyTable<T>.Error) -> Void
}

// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Internal Nested Types

    //
    // Where copied notes land when they don't go into a strand already there.
    //
    internal enum NoteCopyDestination {
        case newParts
        case newStrands(partID: PartID, keepsInstrumentAndDynamics: Bool)
    }
}

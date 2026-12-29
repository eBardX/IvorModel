// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Public Nested Types

    /// Where ``Work/generateStrand(from:into:startingAt:options:seed:mixingWith:)`` puts the strand
    /// it generates.
    public enum StrandDestination {
        /// A new part with this name, after the work’s last. The strand itself is unnamed.
        case newPart(name: String)

        /// A new strand with this name, after the last of the part with this ID.
        case newStrand(name: String, partID: PartID)
    }
}

// MARK: - Hashable

extension Work.StrandDestination: Hashable {
}

// MARK: - Sendable

extension Work.StrandDestination: Sendable {
}

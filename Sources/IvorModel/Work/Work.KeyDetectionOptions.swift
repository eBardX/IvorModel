// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

extension Work {

    // MARK: Public Nested Types

    /// Options for ``Work/detectedKeys(options:)``.
    public struct KeyDetectionOptions {

        // MARK: Public Initializers

        /// Creates key-detection options.
        ///
        /// - Parameter changes:    Whether the key may change between bars. Defaults to
        ///                         `.none`, one key for the whole work.
        /// - Parameter scope:      Which notes count. Defaults to ``Work/Scope/all``.
        public init(changes: KeyDetector.Changes = .none,
                    scope: Scope = .all) {
            self.changes = changes
            self.scope = scope
        }

        // MARK: Public Instance Properties

        /// Whether the key may change between bars.
        public var changes: KeyDetector.Changes

        /// Which notes count.
        public var scope: Scope
    }
}

// MARK: - Equatable

extension Work.KeyDetectionOptions: Equatable {
}

// MARK: - Hashable

extension Work.KeyDetectionOptions: Hashable {
}

// MARK: - Sendable

extension Work.KeyDetectionOptions: Sendable {
}

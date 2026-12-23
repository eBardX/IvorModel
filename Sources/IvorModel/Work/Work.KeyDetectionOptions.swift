// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

private import XestiNumbers
private import XestiTools

extension Work {

    // MARK: Public Nested Types

    /// Options for ``Work/detectedScoreKeys(options:)`` and ``Work/detectedWallKeys(options:)``.
    public struct KeyDetectionOptions {

        // MARK: Public Initializers

        /// Creates key-detection options.
        ///
        /// - Parameter changes:            Whether the key may change between segments. Defaults
        ///                                 to `.none`, one key for the whole work.
        /// - Parameter wallSegmentLength:  How long a segment lasts in a wall-time work. Defaults
        ///                                 to ``defaultWallSegmentLength``.
        /// - Parameter scope:              Which notes count. Defaults to ``Work/Scope/all``.
        public init(changes: KeyDetector.Changes = .none,
                    wallSegmentLength: PositiveDuration<WallDuration> = defaultWallSegmentLength,
                    scope: Scope = .all) {
            self.changes = changes
            self.scope = scope
            self.wallSegmentLength = wallSegmentLength
        }

        // MARK: Public Instance Properties

        /// Whether the key may change between segments.
        public var changes: KeyDetector.Changes

        /// Which notes count.
        public var scope: Scope

        /// How long a segment lasts in a wall-time work. A score-time work is cut at its bars
        /// instead.
        public var wallSegmentLength: PositiveDuration<WallDuration>
    }
}

// MARK: -

extension Work.KeyDetectionOptions {

    // MARK: Public Type Properties

    /// The default length of a wall-time segment: 2 seconds, a whole note at ♩ = 120.
    public static let defaultWallSegmentLength = PositiveDuration(WallDuration(numberValue: 2).require()).require()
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

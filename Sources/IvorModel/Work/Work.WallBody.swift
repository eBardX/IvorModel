// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

extension Work {

    // MARK: Public Nested Types

    /// The body of wall-time content in one pitch notation: its parts and key table.
    public struct WallBody<PitchType: PitchProtocol> {

        // MARK: Public Initializers

        /// Creates a wall-time body.
        ///
        /// - Parameter parts:      The body’s parts, in score order. Defaults to none.
        /// - Parameter keyTable:   The body’s key table. Defaults to an empty one.
        public init(parts: [Part<WallTime, PitchType>] = [],
                    keyTable: KeyTable<WallTime> = KeyTable()) {
            self.keyTable = keyTable
            self.parts = parts
        }

        // MARK: Public Instance Properties

        /// The body’s key table.
        public var keyTable: KeyTable<WallTime>

        /// The body’s parts, in score order.
        public var parts: [Part<WallTime, PitchType>]
    }
}

// MARK: - WallTimeBody

extension Work.WallBody: Work.WallTimeBody {

    // MARK: Public Type Properties

    /// The time basis of every wall-time body: ``TimeBasis/wall``.
    public static var timeBasis: TimeBasis {
        .wall
    }
}

// MARK: - Sendable

extension Work.WallBody: Sendable {
}

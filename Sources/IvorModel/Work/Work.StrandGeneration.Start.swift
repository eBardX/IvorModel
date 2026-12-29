// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming

extension Work.StrandGeneration {

    // MARK: Public Nested Types

    /// Where in a work a generated strand starts, in the work’s time basis.
    public enum Start {
        /// A score time.
        case score(ScoreTime)

        /// A wall time.
        case wall(WallTime)

        // MARK: Internal Initializers

        internal init?(_ time: some TimeProtocol) {
            switch time {
            case let time as ScoreTime:
                self = .score(time)

            case let time as WallTime:
                self = .wall(time)

            default:
                return nil
            }
        }
    }
}

// MARK: -

extension Work.StrandGeneration.Start {

    // MARK: Public Instance Properties

    /// The time basis of the time.
    public var timeBasis: TimeBasis {
        switch self {
        case .score:
            .score

        case .wall:
            .wall
        }
    }

    // MARK: Internal Instance Methods

    //
    // The time, or `nil` if it's in the other time basis.
    //
    internal func time<TimeType: TimeProtocol>(as _: TimeType.Type) -> TimeType? {
        switch self {
        case let .score(time):
            time as? TimeType

        case let .wall(time):
            time as? TimeType
        }
    }
}

// MARK: - Codable

extension Work.StrandGeneration.Start: Codable {
}

// MARK: - Hashable

extension Work.StrandGeneration.Start: Hashable {
}

// MARK: - Sendable

extension Work.StrandGeneration.Start: Sendable {
}

// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Public Nested Types

    /// How one strand of a work was generated from a template: enough to generate it again, with
    /// ``Work/regenerateStrand(_:from:options:seed:)``.
    ///
    /// ``Work/generateStrand(from:into:startingAt:options:seed:mixingWith:)`` makes these. A work
    /// that was itself generated has a ``Work/Generation`` instead.
    public struct StrandGeneration {

        // MARK: Public Initializers

        /// Creates a new strand generation record.
        ///
        /// - Parameter strandID:   The ID of the strand.
        /// - Parameter template:   The template the strand was generated from.
        /// - Parameter options:    The recipe the strand was generated with.
        /// - Parameter seed:       The seed the strand was generated with.
        /// - Parameter start:      Where in the work the generated music starts.
        public init(strandID: StrandID,
                    template: Template.OtherTemplate,
                    options: Template.AnyGenerationOptions,
                    seed: UInt64,
                    start: Start) {
            self.options = options
            self.seed = seed
            self.start = start
            self.strandID = strandID
            self.template = template
        }

        // MARK: Public Instance Properties

        /// The recipe the strand was generated with.
        public let options: Template.AnyGenerationOptions

        /// The seed the strand was generated with.
        public let seed: UInt64

        /// Where in the work the generated music starts. If it starts with a rest, the first note
        /// is later.
        public let start: Start

        /// The ID of the strand.
        public let strandID: StrandID

        /// The template the strand was generated from, with its name at the time. It may since have
        /// been renamed or deleted.
        public let template: Template.OtherTemplate
    }
}

// MARK: -

extension Work.StrandGeneration {

    // MARK: Internal Instance Methods

    //
    // Whether the strand of a work with this time basis and pitch notation can be generated again
    // from this record.
    //
    internal func suits(timeBasis: TimeBasis,
                        pitchNotation: PitchNotation) -> Bool {
        options.timeBasis == timeBasis && options.pitchNotation == pitchNotation && start.timeBasis == timeBasis
    }
}

// MARK: - Codable

extension Work.StrandGeneration: Codable {
}

// MARK: - Hashable

extension Work.StrandGeneration: Hashable {
}

// MARK: - Sendable

extension Work.StrandGeneration: Sendable {
}

// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

extension HarpPedals {

    // MARK: Public Nested Types

    /// The position of one harp pedal, which sets every string of its letter to flat, natural
    /// or sharp.
    ///
    /// A pedal sits in one of three slots: flat is up, natural is in the middle and sharp is
    /// down. Unlike ``Pitch/Accidental``, a position can’t be a double flat or double sharp.
    /// The raw values are part of the file format.
    public enum Position: String {
        /// The flat position (up): the letter’s strings sound a semitone below natural.
        case flat

        /// The natural position (middle).
        case natural

        /// The sharp position (down): the letter’s strings sound a semitone above natural.
        case sharp

        // MARK: Public Initializers

        /// Creates the pedal position that plays an accidental, returning `nil` for a double
        /// flat or double sharp, which no pedal position plays.
        ///
        /// - Parameter accidental: The accidental to play.
        public init?(_ accidental: Pitch.Accidental) {
            switch accidental {
            case .doubleFlat,
                 .doubleSharp:
                return nil

            case .flat:
                self = .flat

            case .natural:
                self = .natural

            case .sharp:
                self = .sharp
            }
        }
    }
}

// MARK: -

extension HarpPedals.Position {

    // MARK: Public Instance Properties

    /// The accidental that strings in this position play.
    public var accidental: Pitch.Accidental {
        switch self {
        case .flat:
            .flat

        case .natural:
            .natural

        case .sharp:
            .sharp
        }
    }
}

// MARK: - CaseIterable

extension HarpPedals.Position: CaseIterable {
}

// MARK: - Codable

extension HarpPedals.Position: Codable {
}

// MARK: - Hashable

extension HarpPedals.Position: Hashable {
}

// MARK: - Sendable

extension HarpPedals.Position: Sendable {
}

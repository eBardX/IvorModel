// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTuning

extension HarpPedals {

    // MARK: Public Nested Types

    /// The foot that works a harp pedal.
    ///
    /// The left foot works the D, C and B pedals; the right foot works the E, F, G and A
    /// pedals. In the pedal diagram the left foot’s pedals run from the outside in and the
    /// right foot’s from the inside out, so B and E are the two pedals nearest the middle.
    public enum Foot {
        /// The left foot, which works the D, C and B pedals.
        case left

        /// The right foot, which works the E, F, G and A pedals.
        case right
    }
}

// MARK: -

extension HarpPedals.Foot {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether two pedals are next to each other on one
    /// foot: D and C, or C and B, on the left; E and F, F and G, or G and A, on the right.
    ///
    /// B and E are next to each other in the pedal diagram but are worked by different feet,
    /// so they aren’t adjacent.
    ///
    /// - Parameter letter1:    The first pedal’s letter.
    /// - Parameter letter2:    The second pedal’s letter.
    ///
    /// - Returns:  `true` if both pedals are on one foot and next to each other there;
    ///             otherwise, `false`.
    public static func areAdjacent(_ letter1: Pitch.Letter,
                                   _ letter2: Pitch.Letter) -> Bool {
        let foot = foot(for: letter1)

        guard foot == self.foot(for: letter2),
              let index1 = foot.letters.firstIndex(of: letter1),
              let index2 = foot.letters.firstIndex(of: letter2)
        else { return false }

        return abs(index1 - index2) == 1
    }

    /// Returns the foot that works a letter’s pedal.
    ///
    /// - Parameter letter: The pedal’s letter.
    ///
    /// - Returns:  ``left`` for D, C and B; ``right`` for E, F, G and A.
    public static func foot(for letter: Pitch.Letter) -> Self {
        switch letter {
        case .a,
             .e,
             .f,
             .g:
            .right

        case .b,
             .c,
             .d:
            .left
        }
    }

    // MARK: Public Instance Properties

    /// The letters of the pedals this foot works, in pedal-diagram order: D, C and B for the
    /// left foot; E, F, G and A for the right.
    public var letters: [Pitch.Letter] {
        switch self {
        case .left:
            [.d, .c, .b]

        case .right:
            [.e, .f, .g, .a]
        }
    }
}

// MARK: - CaseIterable

extension HarpPedals.Foot: CaseIterable {
}

// MARK: - Hashable

extension HarpPedals.Foot: Hashable {
}

// MARK: - Sendable

extension HarpPedals.Foot: Sendable {
}

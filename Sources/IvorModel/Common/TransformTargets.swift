// © 2025–2026 John Gary Pusey (see LICENSE.md)

/// A set of the time-keyed collections that a time-based transform should carry along with the
/// notes: a part’s parameter maps, instrument table, dictionary of pedal tables, harp pedal and
/// muffle tables and mark table, and the work’s own tempo map, meter table and key table.
public struct TransformTargets {

    // MARK: Public Initializers

    /// Creates a set of transform targets from the given raw value.
    ///
    /// - Parameter rawValue:   The raw value of the set.
    public init(rawValue: Int) {
        self.rawValue = rawValue
    }

    // MARK: Public Instance Properties

    /// The raw value of this set.
    public let rawValue: Int
}

// MARK: -

extension TransformTargets {

    // MARK: Public Type Properties

    /// Every target: the parameter maps, the instrument table, the dictionary of pedal tables, the
    /// harp pedal and muffle tables, the mark table, and the work’s own tempo map, meter table and
    /// key table.
    public static let all: Self = [.dynamic, .harpPedal, .instrument, .key, .mark, .meter, .pan, .pedal, .tempo]

    /// The dynamic map.
    public static let dynamic = Self(rawValue: 1 << 0)

    /// The harp tables: the part’s pedal settings, if it is a harp part, and its muffles, which go
    /// wherever the settings go, since a muffle sits relative to the changes it clears.
    ///
    /// Only the time transforms carry them. Transpose and invert change pitch, not time, so they
    /// leave the pedal settings alone, even where they leave the notes uncovered; a whole part’s
    /// transposition or inversion moves the strings its muffles name with its notes.
    public static let harpPedal = Self(rawValue: 1 << 8)

    /// The instrument table.
    public static let instrument = Self(rawValue: 1 << 1)

    /// The work’s own key table, in either time basis. Only meaningful to a whole-work
    /// transform — a `Part` has no key table of its own, so this target is ignored wherever
    /// `TransformTargets` selects among a single part’s maps and table.
    ///
    /// Quantize never carries the key table, as it never carries the meter table: keys
    /// mark notation, not sound.
    public static let key = Self(rawValue: 1 << 6)

    /// The mark table: fermatas not on a note, and caesuras. A transform that scales time
    /// also scales fermata spans.
    public static let mark = Self(rawValue: 1 << 7)

    /// The work’s own meter table. Only meaningful to a whole-work transform — a `Part` has no
    /// meter table of its own, so this target is ignored wherever `TransformTargets` selects among
    /// a single part’s maps and table.
    ///
    /// Quantize never carries the meter table: meter entries mark notation, not sound.
    public static let meter = Self(rawValue: 1 << 5)

    /// The pan map.
    public static let pan = Self(rawValue: 1 << 2)

    /// The dictionary of pedal tables, every pedal alike: sustain, sostenuto, soft, legato, and
    /// portamento.
    ///
    /// Unlike the other targets, a transform of selected notes carries not only the pedal entries
    /// inside the notes’ time range but also the entry that ends a press under way at the end of
    /// it, so that the selection doesn’t leave its release behind.
    public static let pedal = Self(rawValue: 1 << 4)

    /// The work’s own tempo map. Only meaningful to a whole-work transform — a `Part` has no
    /// tempo map of its own, so this target is ignored wherever `TransformTargets` selects among a
    /// single part’s maps and table.
    public static let tempo = Self(rawValue: 1 << 3)
}

// MARK: - OptionSet

extension TransformTargets: OptionSet {
}

// MARK: - Sendable

extension TransformTargets: Sendable {
}

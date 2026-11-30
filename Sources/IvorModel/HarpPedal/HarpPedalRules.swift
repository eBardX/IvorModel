// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

private import XestiTools

/// The thresholds the harp pedal checks use (see ``Work/harpPedalIssues(partID:rules:)``).
///
/// The defaults come from Kondonassis, *The Composer’s Guide to Writing Well for the Modern
/// Harp*, which states its timing rules in seconds. Players and harps differ, so each threshold
/// can be changed.
public struct HarpPedalRules {

    // MARK: Public Initializers

    /// Creates harp pedal rules with the given thresholds.
    ///
    /// - Parameter changeTime:     The least time between two changes by one foot. Defaults to
    ///                             3 seconds.
    /// - Parameter samePedalTime:  The least time between two changes by one foot that each
    ///                             move only the same pedal, in place of `changeTime`. Defaults
    ///                             to 1 second.
    /// - Parameter wireRingTime:   How long a bass wire string rings after it’s played, during
    ///                             which its letter’s pedal shouldn’t move. Defaults to 11
    ///                             seconds.
    /// - Parameter wireStringTop:  The highest bass wire string. Defaults to F2.
    public init(changeTime: PositiveDuration<WallDuration> = Self.defaultChangeTime,
                samePedalTime: PositiveDuration<WallDuration> = Self.defaultSamePedalTime,
                wireRingTime: PositiveDuration<WallDuration> = Self.defaultWireRingTime,
                wireStringTop: Pitch = Self.defaultWireStringTop) {
        self.changeTime = changeTime
        self.samePedalTime = samePedalTime
        self.wireRingTime = wireRingTime
        self.wireStringTop = wireStringTop
    }

    // MARK: Public Instance Properties

    /// The least time between two changes by one foot. A change sooner than this after the same
    /// foot’s previous change is a warning.
    public var changeTime: PositiveDuration<WallDuration>

    /// The least time between two changes by one foot that each move only the same pedal, in
    /// place of ``changeTime``: the foot is already on that pedal.
    public var samePedalTime: PositiveDuration<WallDuration>

    /// How long a bass wire string rings after it’s played. Moving its letter’s pedal sooner
    /// than this after its last attack is a warning, unless the string is replayed at the
    /// change.
    public var wireRingTime: PositiveDuration<WallDuration>

    /// The highest bass wire string, by letter and octave as spelled. A string is identified
    /// by its letter and octave, so only those of this pitch count; its accidental doesn’t.
    public var wireStringTop: Pitch
}

// MARK: -

extension HarpPedalRules {

    // MARK: Public Type Properties

    /// The default least time between two changes by one foot: 3 seconds.
    public static let defaultChangeTime = Self._seconds(3)

    /// The default least time between two changes by one foot that each move only the same
    /// pedal: 1 second.
    public static let defaultSamePedalTime = Self._seconds(1)

    /// The default time a bass wire string rings: 11 seconds.
    public static let defaultWireRingTime = Self._seconds(11)

    /// The default highest bass wire string: F2.
    public static let defaultWireStringTop = Pitch.f2

    // MARK: Private Type Methods

    private static func _seconds(_ seconds: UInt) -> PositiveDuration<WallDuration> {
        PositiveDuration(WallDuration(uintValue: seconds * 1_000_000).require()).require()
    }
}

// MARK: - Equatable

extension HarpPedalRules: Equatable {
}

// MARK: - Sendable

extension HarpPedalRules: Sendable {
}

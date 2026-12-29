// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

internal import IvorTuning

extension HarpMuffle {

    // MARK: Public Type Methods

    /// Returns which of some strings one hand can muffle at once.
    ///
    /// Named strings are muffled by the fingers of one hand, so four at most, all within a tenth
    /// (see ``isPlayable``). When not every string fits, this picks the group with the most of the
    /// `preferred` strings, then the most strings, then the lowest, since those ring longest.
    ///
    /// - Parameter strings:    The strings to muffle.
    /// - Parameter held:       Strings the same hand muffles already, which the group must fit
    ///                         with. Defaults to none.
    /// - Parameter preferred:  The strings that matter most, such as the bass wire strings.
    ///                         Defaults to none.
    ///
    /// - Returns:  The strings of the group, without those in `held`: empty if none fits.
    public static func reachableStrings(_ strings: Set<HarpString>,
                                        with held: Set<HarpString> = [],
                                        preferring preferred: Set<HarpString> = []) -> Set<HarpString> {
        guard Self.strings(held).isPlayable
        else { return [] }

        var best: (strings: [HarpString], preferredCount: Int) = ([], 0)
        let sorted = strings.subtracting(held).sorted()

        for lowest in held.union(strings).sorted() {
            let isInReach = { (string: HarpString) in
                (0..<reach).contains(_index(string) - _index(lowest))
            }

            guard held.allSatisfy(isInReach)
            else { continue }

            let candidates = sorted.filter(isInReach)
            let group = Array((candidates.filter(preferred.contains) + candidates.filter { !preferred.contains($0) })
                .prefix(fingerCount - held.count))
            let preferredCount = group.count(where: preferred.contains)

            if (preferredCount, group.count) > (best.preferredCount, best.strings.count) {
                best = (group, preferredCount)
            }
        }

        return Set(best.strings)
    }

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether a harpist can play this muffle.
    ///
    /// Strings muffled by name are damped by the fingers of one hand, which leaves out the little
    /// finger and stretches a tenth: so there can be four at most, from the lowest to the highest
    /// no more than ten strings (C4 to E5). `C4 E4 G4 C5` can be played, `C4 C5 C6` can’t. Every
    /// other muffle, made with the flat of the hands, can be.
    public var isPlayable: Bool {
        guard case let .strings(strings) = self,
              let lowest = strings.min(),
              let highest = strings.max()
        else { return true }

        return strings.count <= Self.fingerCount && Self._index(highest) - Self._index(lowest) < Self.reach
    }

    // MARK: Private Type Properties

    //
    // The fingers a harpist plays with, on one hand.
    //
    private static var fingerCount: Int {
        4
    }

    //
    // How many neighboring strings one hand spans: a tenth.
    //
    private static var reach: Int {
        10
    }

    // MARK: Private Type Methods

    //
    // A string's place among all strings, counting up.
    //
    private static func _index(_ string: HarpString) -> Int {
        let step = switch string.letter {
        case .a:
            5

        case .b:
            6

        case .c:
            0

        case .d:
            1

        case .e:
            2

        case .f:
            3

        case .g:
            4
        }

        return 7 * string.octave.intValue + step
    }
}

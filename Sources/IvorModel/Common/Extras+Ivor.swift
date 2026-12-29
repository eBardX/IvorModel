// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

extension Extras {

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether these extras mark their note as a harmonic (see
    /// ``Extra/harmonic``).
    public var isHarmonic: Bool {
        elements.contains { $0.name == Extra.harmonic.name }
    }

    /// The number of the bracket that keeps the note from being rolled, or `nil` if it’s under
    /// none (see ``Extra/nonArpeggio``).
    public var nonArpeggioGroup: ArpeggioGroup? {
        guard let bracket = elements.first(where: { $0.name == Extra.nonArpeggio.name }),
              case let .int(number)? = bracket.values.first
        else { return nil }

        return UInt(exactly: number).flatMap { ArpeggioGroup(uintValue: $0) }
    }

    // MARK: Public Instance Methods

    /// Returns these extras with every name normalized (see ``Extra/Name/normalized(_:)``).
    ///
    /// Two extras whose names normalize to the same one become one, keeping the values of the one
    /// that sorts last.
    ///
    /// - Returns:  The extras, with normalized names.
    public func normalizingNames() -> Extras {
        guard elements.contains(where: { Extra.Name.normalized($0.name) != $0.name })
        else { return self }

        let normalized = elements.map {
            Extra(name: Extra.Name.normalized($0.name),
                  values: $0.values)
        }

        return Extras(elements: normalized)
    }

    /// Returns these extras with the note under the bracket with the given number, in place of
    /// any it was under (see ``Extra/nonArpeggio``).
    ///
    /// - Parameter group:  The bracket’s number, or `nil` for no bracket.
    ///
    /// - Returns:  The extras, with only that bracket.
    public func settingNonArpeggioGroup(_ group: ArpeggioGroup?) -> Extras {
        let others = elements.filter { $0.name != Extra.nonArpeggio.name }
        let bracket = group.map { Extra(name: Extra.nonArpeggio.name, values: [.int(Int($0.uintValue))]) }

        return Extras(elements: others + (bracket.map { [$0] } ?? []))
    }
}

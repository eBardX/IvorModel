// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

internal import IvorInstrument
internal import XestiTools

extension Work {

    // MARK: Public Instance Methods

    /// Returns the map that writes a score-time part, or one of its strands, at written pitch.
    ///
    /// A clef can already say the octave an instrument sounds lower by (see
    /// `Instrument.Profile`’s `readsAtPitch(in:)`). Where the staff `strand` is written on has
    /// such a clef (see ``Extra/exportClef``), or for the part as a whole every staff that has a
    /// clef does, the map counts the instrument as not transposing.
    ///
    /// - Parameter part:   A part of this work.
    /// - Parameter strand: One of `part`’s strands, to follow the instrument table it uses, or
    ///                     `nil` to follow the part’s own. Defaults to `nil`.
    ///
    /// - Returns:  The map, which reads this work’s concert keys and the transposition of each
    ///             instrument in effect, a gap counting as ``defaultInstrument``.
    public func writtenPitchMap(for part: Part<ScoreTime, Pitch>,
                                strand: Strand<ScoreTime, Pitch>? = nil) -> WrittenPitchMap<ScoreTime> {
        _writtenPitchMap(for: part,
                         strand: strand,
                         keyTable: scoreKeyTable ?? KeyTable())
    }

    /// Returns the map that writes a wall-time part, or one of its strands, at written pitch.
    ///
    /// A clef can already say the octave an instrument sounds lower by (see
    /// `Instrument.Profile`’s `readsAtPitch(in:)`). Where the staff `strand` is written on has
    /// such a clef (see ``Extra/exportClef``), or for the part as a whole every staff that has a
    /// clef does, the map counts the instrument as not transposing.
    ///
    /// - Parameter part:   A part of this work.
    /// - Parameter strand: One of `part`’s strands, to follow the instrument table it uses, or
    ///                     `nil` to follow the part’s own. Defaults to `nil`.
    ///
    /// - Returns:  The map, which reads this work’s concert keys and the transposition of each
    ///             instrument in effect, a gap counting as ``defaultInstrument``.
    public func writtenPitchMap(for part: Part<WallTime, Pitch>,
                                strand: Strand<WallTime, Pitch>? = nil) -> WrittenPitchMap<WallTime> {
        _writtenPitchMap(for: part,
                         strand: strand,
                         keyTable: wallKeyTable ?? KeyTable())
    }

    // MARK: Private Type Methods

    private static func _clef(of strand: Strand<some TimeProtocol, Pitch>) -> Instrument.Clef? {
        guard case let .string(name) = _value(of: .exportClef, in: strand)
        else { return nil }

        return Instrument.Clef(rawValue: name)
    }

    //
    // The clefs the strands of `part` say they're written in. For one strand, that's its own, or
    // else that of the first strand on the same staff that has one.
    //
    private static func _clefs<T: TimeProtocol>(of part: Part<T, Pitch>,
                                                strand: Strand<T, Pitch>?) -> [Instrument.Clef] {
        guard let strand
        else { return part.strands.compactMap { _clef(of: $0) } }

        if let clef = _clef(of: strand) {
            return [clef]
        }

        guard let staff = _value(of: .exportStaff, in: strand)
        else { return [] }

        let sharing = part.strands.lazy.filter { _value(of: .exportStaff, in: $0) == staff }

        return sharing.compactMap { _clef(of: $0) }.first.map { [$0] } ?? []
    }

    private static func _value(of extra: Extra,
                               in strand: Strand<some TimeProtocol, Pitch>) -> Extra.AssociatedValue? {
        strand.extras?.elements.first { $0.name == extra.name }?.values.first
    }

    // MARK: Private Instance Methods

    private func _writtenPitchMap<T: TimeProtocol>(for part: Part<T, Pitch>,
                                                   strand: Strand<T, Pitch>?,
                                                   keyTable: KeyTable<T>) -> WrittenPitchMap<T> {
        let table = strand.map { part.instrumentTable(for: $0) } ?? part.instrumentTable

        let clefs = Self._clefs(of: part,
                                strand: strand)

        func transposition(at time: T) -> Instrument.Transposition? {
            guard let profile = instruments[resolvedInstrumentID(table[time])]?.profile
            else { return nil }

            if !clefs.isEmpty,
               clefs.allSatisfy({ profile.readsAtPitch(in: $0) }) {
                return nil
            }

            return profile.transposition
        }

        var changes: [(time: T, transposition: Instrument.Transposition?)] = [(.zero, transposition(at: .zero))]

        for entry in table where entry.time > .zero {
            let current = transposition(at: entry.time)

            if changes.last?.transposition != current {
                changes.append((entry.time, current))
            }
        }

        return WrittenPitchMap(transpositionChanges: changes,
                               keyTable: keyTable)
    }
}

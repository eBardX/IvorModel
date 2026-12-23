// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

internal import IvorInstrument

extension Work {

    // MARK: Public Instance Methods

    /// Returns the map that writes a score-time part, or one of its strands, at written pitch.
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

    // MARK: Private Instance Methods

    private func _writtenPitchMap<T: TimeProtocol>(for part: Part<T, Pitch>,
                                                   strand: Strand<T, Pitch>?,
                                                   keyTable: KeyTable<T>) -> WrittenPitchMap<T> {
        let table = strand.map { part.instrumentTable(for: $0) } ?? part.instrumentTable

        func transposition(at time: T) -> Instrument.Transposition? {
            instruments[resolvedInstrumentID(table[time])]?.profile.transposition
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

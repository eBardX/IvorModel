// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTiming
public import IvorTuning

extension Work {

    // MARK: Public Nested Types

    /// How one part, or one strand of a part, of a standard-notation work is written: its
    /// written pitches and keys, at each time, for the transposing instruments it plays.
    ///
    /// Pitches are stored at sounding (concert) pitch. A map turns them into written pitch and
    /// back through the `Instrument.Transposition` of the instrument in effect at each time,
    /// reading the work’s concert key to spell them (see `Instrument.Transposition`’s
    /// `writtenPitch(forConcert:concertKey:)`). It holds everything it needs, so lookups never
    /// go back to the work. Make one with
    /// ``Work/writtenPitchMap(for:strand:)-(Part<ScoreTime,Pitch>,_)`` or
    /// ``Work/writtenPitchMap(for:strand:)-(Part<WallTime,Pitch>,_)``.
    ///
    /// Where no instrument transposes, the map is an identity (``isIdentity``): pitches and
    /// keys come back unchanged.
    public struct WrittenPitchMap<TimeType: TimeProtocol> {

        // MARK: Public Instance Properties

        /// Every change of transposition, in time order: the transposition in force from time
        /// zero, then one entry wherever the instrument in effect changes to one that
        /// transposes differently. `nil` stands for no transposition.
        public let transpositionChanges: [(time: TimeType, transposition: Instrument.Transposition?)]

        // MARK: Internal Initializers

        //
        // `transpositionChanges` must start at time zero, be in time order, and never repeat a
        // transposition in consecutive entries.
        //
        internal init(transpositionChanges: [(time: TimeType, transposition: Instrument.Transposition?)],
                      keyTable: KeyTable<TimeType>) {
            self.keyTable = keyTable
            self.transpositionChanges = transpositionChanges
        }

        // MARK: Private Instance Properties

        private let keyTable: KeyTable<TimeType>
    }
}

// MARK: -

extension Work.WrittenPitchMap {

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether no instrument this map covers transposes, so that
    /// every pitch and key is written as it sounds.
    public var isIdentity: Bool {
        transpositionChanges.allSatisfy { $0.transposition == nil }
    }

    /// Every change of written key, in time order: one entry wherever the concert key or the
    /// transposition changes and the written key differs from the one before.
    ///
    /// For an identity map, these are exactly the concert key table’s entries. `nil` stands
    /// for no key, after a key that could not be written.
    public var writtenKeyChanges: [(time: TimeType, key: Key?)] {
        guard !isIdentity
        else { return keyTable.map { ($0.time, $0.key) } }

        let times = Set(keyTable.map(\.time) + transpositionChanges.map(\.time)).sorted()
        var result: [(time: TimeType, key: Key?)] = []

        for time in times {
            let key = writtenKey(at: time)

            if let previous = result.last {
                if previous.key != key {
                    result.append((time, key))
                }
            } else if key != nil {
                result.append((time, key))
            }
        }

        return result
    }

    // MARK: Public Instance Methods

    /// Returns the concert pitch a written pitch stands for at the given time.
    ///
    /// - Parameter pitch:  The written pitch.
    /// - Parameter time:   The time of the note, such as its attack.
    ///
    /// - Returns:  The concert pitch, or `nil` if it can’t be represented.
    public func concertPitch(forWritten pitch: Pitch,
                             at time: TimeType) -> Pitch? {
        guard let transposition = transposition(at: time)
        else { return pitch }

        return transposition.concertPitch(forWritten: pitch,
                                          concertKey: keyTable.key(at: time))
    }

    /// Returns the transposition of the instrument in effect at the given time.
    ///
    /// - Parameter time:   The time.
    ///
    /// - Returns:  The transposition, or `nil` if the instrument sounds as written.
    public func transposition(at time: TimeType) -> Instrument.Transposition? {
        //
        // Times before zero take the transposition in force from the start.
        //
        (transpositionChanges.last { $0.time <= time } ?? transpositionChanges.first)?.transposition
    }

    /// Returns the key in force at the given time, as written.
    ///
    /// - Parameter time:   The time.
    ///
    /// - Returns:  The written key, or `nil` if no key is in force or it can’t be written.
    public func writtenKey(at time: TimeType) -> Key? {
        guard let key = keyTable.key(at: time)
        else { return nil }

        guard let transposition = transposition(at: time)
        else { return key }

        return transposition.writtenKey(forConcert: key)
    }

    /// Returns the written form of a concert pitch at the given time.
    ///
    /// - Parameter pitch:  The concert (sounding) pitch.
    /// - Parameter time:   The time of the note, such as its attack.
    ///
    /// - Returns:  The written pitch, or `nil` if it can’t be represented.
    public func writtenPitch(forConcert pitch: Pitch,
                             at time: TimeType) -> Pitch? {
        guard let transposition = transposition(at: time)
        else { return pitch }

        return transposition.writtenPitch(forConcert: pitch,
                                          concertKey: keyTable.key(at: time))
    }
}

// MARK: - Sendable

extension Work.WrittenPitchMap: Sendable {
}

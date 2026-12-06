// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTiming
public import XestiTools

/// A time-indexed table of a harp part’s pedal settings.
///
/// Each entry is a step: its full setting (`HarpPedals`) is in force from its time until the
/// next entry’s. Before the first entry, the part isn’t pedaled yet, which is different from all
/// naturals, so the table’s subscript returns `nil` there.
///
/// There’s at most one entry per time, since two settings at one moment mean nothing. Inserting
/// at an occupied time replaces that entry’s setting, and a transform that brings two entries
/// to one time keeps the later one. An entry that would repeat the setting before it adds
/// nothing, so ``insert(time:pedals:extras:)`` folds it into that entry, and ``simplify()``
/// removes repeats already in the table.
public struct HarpPedalTable<TimeType: TimeProtocol> {

    // MARK: Public Initializers

    /// Creates a new, empty harp pedal table.
    public init() {
        self.init(entries: [])
    }

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether any entry in this harp pedal table carries extra data.
    public private(set) var hasExtras: Bool

    // MARK: Internal Initializers

    internal init(entries: [StoredEntry]) {
        self.entries = entries
        self.hasExtras = Self.hasExtras(in: entries)
    }

    // MARK: Internal Instance Properties

    internal var entries: [StoredEntry]
}

// MARK: -

extension HarpPedalTable {

    // MARK: Public Instance Properties

    /// The time range spanned by this table’s entries, from the first entry’s time to the last
    /// one’s, or `nil` if the table is empty.
    public var timeRange: ClosedRange<TimeType>? {
        guard let first = entries.first,
              let last = entries.last
        else { return nil }

        return first.time...last.time
    }

    // MARK: Public Instance Subscripts

    /// Returns the pedal setting in force at the given time.
    ///
    /// - Parameter time:   The time at which to query the setting.
    ///
    /// - Returns:  The setting of the last entry at or before `time`, or `nil` if there is none:
    ///             the part isn’t pedaled yet.
    public subscript(_ time: TimeType) -> HarpPedals? {
        governingIndex(at: time).map { entries[$0].pedals }
    }

    // MARK: Public Instance Methods

    /// Returns the pedal changes an entry makes: the pedals whose positions differ from the
    /// entry before it.
    ///
    /// - Parameter index:  A valid position in this table, other than ``endIndex``.
    ///
    /// - Returns:  The changes from the previous entry’s setting, or `nil` for the first entry,
    ///             which sets every pedal rather than changing some.
    public func changes(at index: Index) -> HarpPedals.Changes? {
        guard index.offset > entries.startIndex
        else { return nil }

        return entries[index.offset].pedals.changes(from: entries[index.offset - 1].pedals)
    }

    /// Inserts a pedal setting into this table at the given time.
    ///
    /// If an entry already sits at `time`, its setting and extras are replaced instead, keeping
    /// its identity. Otherwise, if the new entry would repeat the entry before it — same setting
    /// and extras — it would add nothing, and is folded into that entry.
    ///
    /// - Parameter time:   The time at which the setting takes effect.
    /// - Parameter pedals: The full pedal setting.
    /// - Parameter extras: Optional extra data attached to the entry. Defaults to `nil`.
    ///
    /// - Returns:  A pair of the identity that now addresses this setting — a freshly generated
    ///             identity for a new entry, the existing entry’s when one at `time` was
    ///             replaced, or the previous entry’s when the insertion folded into it — and
    ///             `inserted`, `true` if a new entry was added and `false` otherwise.
    @discardableResult
    public mutating func insert(time: TimeType,
                                pedals: HarpPedals,
                                extras: Extras? = nil) -> (entryID: EntryID, inserted: Bool) {
        if let position = entryIndex(at: time) {
            let entryID = entries[position].entryID

            entries[position] = StoredEntry(entryID: entryID,
                                            time: time,
                                            pedals: pedals,
                                            extras: extras)
            hasExtras = Self.hasExtras(in: entries)

            return (entryID, false)
        }

        let entry = StoredEntry(time: time,
                                pedals: pedals,
                                extras: extras)
        let position = insertionIndex(for: time)

        if position > entries.startIndex,
           entries[position - 1].repeats(entry) {
            return (entries[position - 1].entryID, false)
        }

        entries.insert(entry,
                       at: position)

        if entry.extras != nil {
            hasExtras = true
        }

        return (entry.entryID, true)
    }

    /// Moves the entry with the given identity to a new time, keeping its identity, setting and
    /// extras.
    ///
    /// - Parameter entryID:    The identity of the entry to move.
    /// - Parameter time:       The new time for the entry.
    ///
    /// - Returns:  `true` if `entryID` identified an entry, `false` if it named no entry and
    ///             nothing happened.
    ///
    /// - Throws:   ``HarpPedalTable/Error/entryExists(_:)`` if another entry already sits at
    ///             `time`.
    @discardableResult
    public mutating func move(entryID: EntryID,
                              to time: TimeType) throws(Error) -> Bool {
        guard let position = firstIndex(entryID: entryID)
        else { return false }

        let entry = entries[position]

        guard entry.time != time
        else { return true }

        guard entryIndex(at: time) == nil
        else { throw Error.entryExists(time) }

        entries.remove(at: position)
        entries.insert(entry.moved(to: time),
                       at: insertionIndex(for: time))

        return true
    }

    /// Removes the entry with the given identity, if present.
    ///
    /// - Parameter entryID:    The identity of the entry to remove. An identity naming no entry
    ///                         is ignored.
    ///
    /// - Returns:  `true` if `entryID` identified an entry and it was removed, `false` if
    ///             `entryID` named no entry and nothing happened.
    @discardableResult
    public mutating func remove(entryID: EntryID) -> Bool {
        guard let position = firstIndex(entryID: entryID)
        else { return false }

        entries.remove(at: position)
        hasExtras = Self.hasExtras(in: entries)

        return true
    }

    /// Removes every entry from this table, leaving the part unpedaled.
    public mutating func removeAll() {
        entries.removeAll()
        hasExtras = false
    }

    /// Replaces the setting and extras of the entry with the given identity, in place, keeping
    /// its identity and time.
    ///
    /// Only this entry changes: later entries keep their settings, and an entry that now
    /// repeats its neighbor is left for ``simplify()`` to remove.
    ///
    /// - Parameter entryID:    The identity of the entry to update.
    /// - Parameter pedals:     The new full pedal setting for the entry.
    /// - Parameter extras:     The new optional extra data for the entry. Defaults to `nil`.
    ///
    /// - Returns:  `true` if `entryID` identified an entry and it was updated, `false` if it
    ///             named no entry and nothing happened.
    @discardableResult
    public mutating func update(entryID: EntryID,
                                pedals: HarpPedals,
                                extras: Extras? = nil) -> Bool {
        guard let position = firstIndex(entryID: entryID)
        else { return false }

        entries[position] = StoredEntry(entryID: entryID,
                                        time: entries[position].time,
                                        pedals: pedals,
                                        extras: extras)
        hasExtras = Self.hasExtras(in: entries)

        return true
    }
}

// MARK: - Codable

extension HarpPedalTable: Codable {

    // MARK: Public Initializers

    /// Creates a harp pedal table by decoding from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted, or if its entries
    ///             are out of order or share a time.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let decodedEntries = try container.decode([StoredEntry].self,
                                                  forKey: .entries)

        guard zip(decodedEntries, decodedEntries.dropFirst()).allSatisfy({ $0.time < $1.time })
        else { throw DecodingError.dataCorruptedError(forKey: .entries,
                                                      in: container,
                                                      debugDescription: "Harp pedal table entries out of order or sharing a time") }

        self.init(entries: decodedEntries)
    }

    // MARK: Public Instance Methods

    /// Encodes this harp pedal table into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        try container.encode(entries,
                             forKey: .entries)
    }

    // MARK: Private Nested Types

    private enum CodingKeys: String, CodingKey {
        case entries
    }
}

// MARK: - Equatable

extension HarpPedalTable: Equatable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether two harp pedal tables have the same content:
    /// the same entries — times, settings and extras — in the same order. Entry identities
    /// aren’t compared.
    ///
    /// - Parameter lhs:    The left-hand harp pedal table.
    /// - Parameter rhs:    The right-hand harp pedal table.
    ///
    /// - Returns:  `true` if `lhs` and `rhs` have the same content.
    public static func == (lhs: Self,
                           rhs: Self) -> Bool {
        lhs.entries == rhs.entries
    }
}

// MARK: - RandomAccessCollection

extension HarpPedalTable: RandomAccessCollection {

    // MARK: Public Instance Properties

    /// The position one past the last entry in this harp pedal table.
    public var endIndex: Index {
        Index(entries.endIndex)
    }

    /// The position of the first entry in this harp pedal table, or ``endIndex`` if the table is
    /// empty.
    public var startIndex: Index {
        Index(entries.startIndex)
    }

    // MARK: Public Instance Subscripts

    /// Returns the entry at the given position.
    ///
    /// - Parameter position:   A valid position in this harp pedal table, other than
    ///                         ``endIndex``.
    ///
    /// - Returns:  The ``Entry`` at `position`.
    public subscript(position: Index) -> Entry {
        Entry(entries[position.offset])
    }

    // MARK: Public Instance Methods

    /// Returns the number of positions between two positions in this harp pedal table.
    ///
    /// - Parameter start:  A valid position in this harp pedal table.
    /// - Parameter end:    Another valid position in this harp pedal table.
    ///
    /// - Returns:  The distance from `start` to `end`, negative if `end` precedes `start`.
    public func distance(from start: Index,
                         to end: Index) -> Int {
        end.offset - start.offset
    }

    /// Returns a position offset by the given distance from the given position.
    ///
    /// - Parameter index:      A valid position in this harp pedal table.
    /// - Parameter distance:   The distance to offset `index` by.
    ///
    /// - Returns:  The position `distance` positions from `index`.
    public func index(_ index: Index,
                      offsetBy distance: Int) -> Index {
        Index(index.offset + distance)
    }

    /// Returns the position immediately after the given position.
    ///
    /// - Parameter index:  A valid position in this harp pedal table, other than ``endIndex``.
    ///
    /// - Returns:  The position after `index`.
    public func index(after index: Index) -> Index {
        Index(index.offset + 1)
    }

    /// Returns the position immediately before the given position.
    ///
    /// - Parameter index:  A valid position in this harp pedal table, other than
    ///                     ``startIndex``.
    ///
    /// - Returns:  The position before `index`.
    public func index(before index: Index) -> Index {
        Index(index.offset - 1)
    }
}

// MARK: - Sendable

extension HarpPedalTable: Sendable {
}

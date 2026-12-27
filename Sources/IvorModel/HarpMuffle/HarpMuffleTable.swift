// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorTiming
public import XestiTools

/// A time-indexed table of a harp part’s muffles.
///
/// Entries are kept in time order. Several may share a time — a bass muffle and a string above
/// the wire range, say — and keep the order they were inserted in. Only an entry identical to its
/// neighbor at the same time (the same muffle and extras) adds nothing, so inserting one folds it
/// into that neighbor.
public struct HarpMuffleTable<TimeType: TimeProtocol> {

    // MARK: Public Initializers

    /// Creates a new, empty harp muffle table.
    public init() {
        self.init(entries: [])
    }

    // MARK: Public Instance Properties

    /// A Boolean value indicating whether any entry in this harp muffle table carries extra data.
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

extension HarpMuffleTable {

    // MARK: Public Instance Properties

    /// The closed range from the earliest muffle’s time to the latest, or `nil` if the table is
    /// empty.
    public var timeRange: ClosedRange<TimeType>? {
        guard let first = entries.first,
              let last = entries.last
        else { return nil }

        return first.time...last.time
    }

    // MARK: Public Instance Methods

    /// Inserts a muffle into this table at the given time, after any entries already at that time.
    ///
    /// If the last entry already at that time is identical — same muffle and extras — the new
    /// entry would add nothing, and is folded into it instead.
    ///
    /// - Parameter time:   The time of the muffle.
    /// - Parameter muffle: The muffle to insert.
    /// - Parameter extras: Optional extra data attached to the entry. Defaults to `nil`.
    ///
    /// - Returns:  A pair of the identity that now addresses this entry — a freshly generated
    ///             identity, unless the insertion folded into the identical entry before it, in
    ///             which case that entry’s identity — and `inserted`, `true` if a new entry was
    ///             added and `false` if it folded instead.
    @discardableResult
    public mutating func insert(time: TimeType,
                                muffle: HarpMuffle,
                                extras: Extras? = nil) -> (entryID: EntryID, inserted: Bool) {
        _insert(StoredEntry(time: time,
                            muffle: muffle,
                            extras: extras))
    }

    /// Moves the entry with the given identity to a new time, keeping its muffle and extras, and
    /// re-sorts it into place after any entries already at that time.
    ///
    /// The one case where `entryID` stops identifying the moved entry afterward is when the move
    /// lands it right after an identical entry — the case ``insert(time:muffle:extras:)`` folds.
    /// There, the returned identity is the survivor’s instead.
    ///
    /// - Parameter entryID:    The identity of the entry to move.
    /// - Parameter time:       The new time for the entry.
    ///
    /// - Returns:  The identity that now addresses this entry’s content, or `nil` if `entryID`
    ///             did not identify any entry and nothing moved.
    @discardableResult
    public mutating func move(entryID: EntryID,
                              to time: TimeType) -> EntryID? {
        guard let position = firstIndex(entryID: entryID)
        else { return nil }

        let entry = entries.remove(at: position)

        return _insert(entry.moved(to: time)).entryID
    }

    /// Returns the strings muffled by name at a time, by however many entries: together they’re for
    /// one hand (see `HarpMuffle.isPlayable`).
    ///
    /// - Parameter time:   The time.
    ///
    /// - Returns:  The strings; empty if no entry at `time` names any.
    public func namedStrings(at time: TimeType) -> Set<HarpString> {
        entries.reduce(into: []) { strings, entry in
            if entry.time == time,
               case let .strings(named) = entry.muffle {
                strings.formUnion(named)
            }
        }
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

    /// Removes every entry.
    public mutating func removeAll() {
        entries.removeAll()
        hasExtras = false
    }

    /// Replaces the muffle and extras of the entry with the given identity, in place.
    ///
    /// Unlike a ``remove(entryID:)`` followed by an ``insert(time:muffle:extras:)``, this keeps
    /// the entry’s identity and its place among entries at the same time.
    ///
    /// The edit can make this entry identical to the entry just before or after it. When that
    /// happens, `entryID` keeps addressing the entry that was just updated, and the *other* one
    /// is removed instead, since the caller holds `entryID` and goes on using it.
    ///
    /// - Parameter entryID:    The identity of the entry to update. An identity naming no entry
    ///                         is ignored.
    /// - Parameter muffle:     The new muffle for the entry.
    /// - Parameter extras:     The new optional extra data for the entry. Defaults to `nil`.
    ///
    /// - Returns:  A pair of `updated`, `true` if `entryID` identified an entry and it was
    ///             updated — and `removedEntryIDs`, the identities of the neighbors removed
    ///             because the edit made them identical to it: none, one, or both.
    @discardableResult
    public mutating func update(entryID: EntryID,
                                muffle: HarpMuffle,
                                extras: Extras? = nil) -> (updated: Bool, removedEntryIDs: [EntryID]) {
        guard let position = firstIndex(entryID: entryID)
        else { return (false, []) }

        entries[position] = StoredEntry(entryID: entryID,
                                        time: entries[position].time,
                                        muffle: muffle,
                                        extras: extras)

        //
        // The later neighbor goes first, so `position` still addresses the updated entry when
        // checking the earlier one.
        //
        var removedEntryIDs: [EntryID] = []

        if position + 1 < entries.endIndex,
           entries[position + 1] == entries[position] {
            removedEntryIDs.append(entries.remove(at: position + 1).entryID)
        }

        if position > entries.startIndex,
           entries[position - 1] == entries[position] {
            removedEntryIDs.append(entries.remove(at: position - 1).entryID)
        }

        hasExtras = Self.hasExtras(in: entries)

        return (true, removedEntryIDs)
    }

    // MARK: Private Instance Methods

    private mutating func _insert(_ entry: StoredEntry) -> (entryID: EntryID, inserted: Bool) {
        let position = insertionIndex(for: entry.time)

        if position > entries.startIndex,
           entries[position - 1] == entry {
            return (entries[position - 1].entryID, false)
        }

        entries.insert(entry,
                       at: position)

        if entry.extras != nil {
            hasExtras = true
        }

        return (entry.entryID, true)
    }
}

// MARK: - Codable

extension HarpMuffleTable: Codable {

    // MARK: Public Initializers

    /// Creates a harp muffle table by decoding from the provided decoder.
    ///
    /// The entries are sorted by time, keeping their order at the same time, and an entry
    /// identical to the one before it is folded into it, the same rule
    /// ``insert(time:muffle:extras:)`` applies to a live table.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let entries = try container.decode([StoredEntry].self,
                                           forKey: .entries)

        self.init(entries: Self.resolved(entries))
    }

    // MARK: Public Instance Methods

    /// Encodes this harp muffle table into the provided encoder.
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

extension HarpMuffleTable: Equatable {
}

// MARK: - RandomAccessCollection

extension HarpMuffleTable: RandomAccessCollection {

    // MARK: Public Instance Properties

    /// The position one past the last entry in this table.
    public var endIndex: Index {
        Index(entries.endIndex)
    }

    /// The position of the first entry in this table, or ``endIndex`` if it is empty.
    public var startIndex: Index {
        Index(entries.startIndex)
    }

    // MARK: Public Instance Subscripts

    /// Returns the entry at the given position.
    ///
    /// - Parameter position:   A valid position in this table, other than ``endIndex``.
    ///
    /// - Returns:  The ``Entry`` at `position`.
    public subscript(position: Index) -> Entry {
        Entry(entries[position.offset])
    }

    // MARK: Public Instance Methods

    /// Returns the number of positions between two positions in this table.
    ///
    /// - Parameter start:  A valid position in this table.
    /// - Parameter end:    Another valid position in this table.
    ///
    /// - Returns:  The distance from `start` to `end`, negative if `end` precedes `start`.
    public func distance(from start: Index,
                         to end: Index) -> Int {
        end.offset - start.offset
    }

    /// Returns a position offset by the given distance from the given position.
    ///
    /// - Parameter index:      A valid position in this table.
    /// - Parameter distance:   The distance to offset `index` by.
    ///
    /// - Returns:  The position `distance` positions from `index`.
    public func index(_ index: Index,
                      offsetBy distance: Int) -> Index {
        Index(index.offset + distance)
    }

    /// Returns the position immediately after the given position.
    ///
    /// - Parameter index:  A valid position in this table, other than ``endIndex``.
    ///
    /// - Returns:  The position after `index`.
    public func index(after index: Index) -> Index {
        Index(index.offset + 1)
    }

    /// Returns the position immediately before the given position.
    ///
    /// - Parameter index:  A valid position in this table, other than ``startIndex``.
    ///
    /// - Returns:  The position before `index`.
    public func index(before index: Index) -> Index {
        Index(index.offset - 1)
    }
}

// MARK: - Sendable

extension HarpMuffleTable: Sendable {
}

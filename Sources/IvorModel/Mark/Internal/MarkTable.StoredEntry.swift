// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension MarkTable {

    // MARK: Internal Nested Types

    internal enum StoredEntry {
        case extended(EntryID, TimeType, Mark<TimeType>, Extras)
        case simple(EntryID, TimeType, Mark<TimeType>)

        // MARK: Internal Initializers

        //
        // `entryID` defaults to a fresh identity — the common case, a newly inserted or
        // decoded entry. Passing one explicitly keeps an existing identity across a content
        // change: a move, an update, or a transform.
        //
        internal init(entryID: EntryID = EntryID(),
                      time: TimeType,
                      mark: Mark<TimeType>,
                      extras: Extras?) {
            if let extras, !extras.isEmpty {
                self = .extended(entryID, time, mark, extras)
            } else {
                self = .simple(entryID, time, mark)
            }
        }
    }
}

// MARK: -

extension MarkTable.StoredEntry {

    // MARK: Internal Instance Properties

    internal var entryID: EntryID {
        switch self {
        case let .extended(entryID, _, _, _),
            let .simple(entryID, _, _):
            entryID
        }
    }

    internal var extras: Extras? {
        switch self {
        case let .extended(_, _, _, extras):
            extras

        default:
            nil
        }
    }

    internal var mark: Mark<TimeType> {
        switch self {
        case let .extended(_, _, mark, _),
            let .simple(_, _, mark):
            mark
        }
    }

    internal var time: TimeType {
        switch self {
        case let .extended(_, time, _, _),
            let .simple(_, time, _):
            time
        }
    }
}

// MARK: - Codable

extension MarkTable.StoredEntry: Codable {

    // MARK: Internal Initializers

    //
    // Identity is never encoded (see `EntryID`'s doc comment), so decoding always
    // assigns a fresh one via the default parameter — indistinguishable from a
    // freshly inserted entry.
    //
    internal init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()

        let time = try container.decode(TimeType.self)
        let mark = try container.decode(Mark<TimeType>.self)
        let extras = try container.decodeIfPresent(Extras.self)?.normalizingNames()

        self.init(time: time,
                  mark: mark,
                  extras: extras)
    }

    // MARK: Internal Instance Methods

    internal func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()

        try container.encode(time)
        try container.encode(mark)

        if let extras {
            try container.encode(extras)
        }
    }
}

// MARK: - Comparable

extension MarkTable.StoredEntry: Comparable {

    // MARK: Internal Type Methods

    internal static func < (lhs: Self,
                            rhs: Self) -> Bool {
        lhs.time < rhs.time
    }
}

// MARK: - Equatable

extension MarkTable.StoredEntry: Equatable {

    // MARK: Internal Type Methods

    //
    // Identity is deliberately excluded: two entries are equal here exactly when they carry the
    // same time, mark and extras, regardless of which `EntryID` each holds. This is what lets
    // `insert`'s exact-duplicate check work.
    //
    internal static func == (lhs: Self,
                             rhs: Self) -> Bool {
        (lhs.time, lhs.mark, lhs.extras) == (rhs.time, rhs.mark, rhs.extras)
    }
}

// MARK: - Sendable

extension MarkTable.StoredEntry: Sendable {
}

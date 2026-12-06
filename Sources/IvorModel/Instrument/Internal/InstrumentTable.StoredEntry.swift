// © 2025–2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension InstrumentTable {

    // MARK: Internal Nested Types

    internal enum StoredEntry {
        case extended(EntryID, TimeType, InstrumentID?, Extras)
        case simple(EntryID, TimeType, InstrumentID?)

        // MARK: Internal Initializers

        //
        // `entryID` defaults to a fresh identity — the common case, a newly inserted or
        // decoded entry. Passing one explicitly is for the one caller that needs to
        // keep an existing identity across a content change:
        // `update(entryID:instrumentID:extras:)`.
        //
        internal init(entryID: EntryID = EntryID(),
                      time: TimeType,
                      instrumentID: InstrumentID?,
                      extras: Extras?) {
            if let extras, !extras.isEmpty {
                self = .extended(entryID, time, instrumentID, extras)
            } else {
                self = .simple(entryID, time, instrumentID)
            }
        }
    }
}

// MARK: -

extension InstrumentTable.StoredEntry {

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

    internal var instrumentID: InstrumentID? {
        switch self {
        case let .extended(_, _, instrumentID, _),
            let .simple(_, _, instrumentID):
            instrumentID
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

extension InstrumentTable.StoredEntry: Codable {

    // MARK: Internal Initializers

    //
    // Identity is never encoded (see `EntryID`'s doc comment), so decoding always
    // assigns a fresh one via the default parameter — indistinguishable from a
    // freshly inserted entry.
    //
    internal init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()

        let time = try container.decode(TimeType.self)
        let instrumentID: InstrumentID? = try container.decodeNil() ? nil : container.decode(InstrumentID.self)
        let extras = try container.decodeIfPresent(Extras.self)?.normalizingNames()

        self.init(time: time,
                  instrumentID: instrumentID,
                  extras: extras)
    }

    // MARK: Internal Instance Methods

    internal func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()

        try container.encode(time)
        if let instrumentID {
            try container.encode(instrumentID)
        } else {
            try container.encodeNil()
        }

        if let extras {
            try container.encode(extras)
        }
    }
}

// MARK: - Comparable

extension InstrumentTable.StoredEntry: Comparable {

    // MARK: Internal Type Methods

    internal static func < (lhs: Self,
                            rhs: Self) -> Bool {
        lhs.time < rhs.time
    }
}

// MARK: - Equatable

extension InstrumentTable.StoredEntry: Equatable {

    // MARK: Internal Type Methods

    //
    // Identity is deliberately excluded: two entries are equal here exactly when
    // they carry the same time, instrument identity, and extras, regardless of which
    // `EntryID` each holds. This is what lets `insert`'s exact-duplicate check keep
    // working — a synthesized `==` that compared identity too would make every
    // content-identical pair unequal, since each gets a fresh, distinct entryID.
    //
    internal static func == (lhs: Self,
                             rhs: Self) -> Bool {
        (lhs.time, lhs.instrumentID, lhs.extras) == (rhs.time, rhs.instrumentID, rhs.extras)
    }
}

// MARK: - Sendable

extension InstrumentTable.StoredEntry: Sendable {
}

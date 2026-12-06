// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import XestiTools

extension HarpMuffleTable {

    // MARK: Internal Nested Types

    internal enum StoredEntry {
        case extended(EntryID, TimeType, HarpMuffle, Extras)
        case simple(EntryID, TimeType, HarpMuffle)

        // MARK: Internal Initializers

        //
        // `entryID` defaults to a fresh identity — the common case, a newly inserted or
        // decoded entry. Passing one explicitly keeps an existing identity across a content
        // change: a move, an update, or a transform.
        //
        internal init(entryID: EntryID = EntryID(),
                      time: TimeType,
                      muffle: HarpMuffle,
                      extras: Extras?) {
            if let extras, !extras.isEmpty {
                self = .extended(entryID, time, muffle, extras)
            } else {
                self = .simple(entryID, time, muffle)
            }
        }
    }
}

// MARK: -

extension HarpMuffleTable.StoredEntry {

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

    internal var muffle: HarpMuffle {
        switch self {
        case let .extended(_, _, muffle, _),
            let .simple(_, _, muffle):
            muffle
        }
    }

    internal var time: TimeType {
        switch self {
        case let .extended(_, time, _, _),
            let .simple(_, time, _):
            time
        }
    }

    // MARK: Internal Instance Methods

    //
    // This entry, keeping its identity, muffle and extras, at another time.
    //
    internal func moved(to time: TimeType) -> Self {
        Self(entryID: entryID,
             time: time,
             muffle: muffle,
             extras: extras)
    }
}

// MARK: - Codable

extension HarpMuffleTable.StoredEntry: Codable {

    // MARK: Internal Initializers

    //
    // Identity is never encoded (see `EntryID`'s doc comment), so decoding always assigns a
    // fresh one via the default parameter — indistinguishable from a freshly inserted entry.
    //
    internal init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()

        let time = try container.decode(TimeType.self)
        let muffle = try container.decode(HarpMuffle.self)
        let extras = try container.decodeIfPresent(Extras.self)?.normalizingNames()

        self.init(time: time,
                  muffle: muffle,
                  extras: extras)
    }

    // MARK: Internal Instance Methods

    internal func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()

        try container.encode(time)
        try container.encode(muffle)

        if let extras {
            try container.encode(extras)
        }
    }
}

// MARK: - Equatable

extension HarpMuffleTable.StoredEntry: Equatable {

    // MARK: Internal Type Methods

    //
    // Identity is deliberately excluded: two entries are equal here exactly when they carry the
    // same time, muffle and extras, regardless of which `EntryID` each holds. This is what lets
    // `insert`'s exact-duplicate check work.
    //
    internal static func == (lhs: Self,
                             rhs: Self) -> Bool {
        (lhs.time, lhs.muffle, lhs.extras) == (rhs.time, rhs.muffle, rhs.extras)
    }
}

// MARK: - Sendable

extension HarpMuffleTable.StoredEntry: Sendable {
}

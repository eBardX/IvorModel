// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import XestiTools

extension HarpPedalTable {

    // MARK: Internal Nested Types

    internal enum StoredEntry {
        case extended(EntryID, TimeType, HarpPedals, Extras)
        case simple(EntryID, TimeType, HarpPedals)

        // MARK: Internal Initializers

        //
        // `entryID` defaults to a fresh identity — the common case, a newly inserted or
        // decoded entry. Passing one explicitly keeps an existing identity across a content
        // change, as `update(entryID:pedals:extras:)`, `move(entryID:to:)` and the
        // transforms do.
        //
        internal init(entryID: EntryID = EntryID(),
                      time: TimeType,
                      pedals: HarpPedals,
                      extras: Extras?) {
            if let extras, !extras.isEmpty {
                self = .extended(entryID, time, pedals, extras)
            } else {
                self = .simple(entryID, time, pedals)
            }
        }
    }
}

// MARK: -

extension HarpPedalTable.StoredEntry {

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

    internal var pedals: HarpPedals {
        switch self {
        case let .extended(_, _, pedals, _),
            let .simple(_, _, pedals):
            pedals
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
    // This entry, keeping its identity, setting and extras, at another time.
    //
    internal func moved(to time: TimeType) -> Self {
        Self(entryID: entryID,
             time: time,
             pedals: pedals,
             extras: extras)
    }

    //
    // Whether this entry says the same as `other`: the same setting and extras, whatever their
    // times and identities.
    //
    internal func repeats(_ other: Self) -> Bool {
        pedals == other.pedals && extras == other.extras
    }
}

// MARK: - Codable

extension HarpPedalTable.StoredEntry: Codable {

    // MARK: Internal Initializers

    //
    // Identity is never encoded (see `EntryID`'s doc comment), so decoding always
    // assigns a fresh one via the default parameter — indistinguishable from a
    // freshly inserted entry.
    //
    internal init(from decoder: any Decoder) throws {
        var container = try decoder.unkeyedContainer()

        let time = try container.decode(TimeType.self)
        let pedals = try container.decode(HarpPedals.self)
        let extras = try container.decodeIfPresent(Extras.self)?.normalizingNames()

        self.init(time: time,
                  pedals: pedals,
                  extras: extras)
    }

    // MARK: Internal Instance Methods

    internal func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()

        try container.encode(time)
        try container.encode(pedals)

        if let extras {
            try container.encode(extras)
        }
    }
}

// MARK: - Equatable

extension HarpPedalTable.StoredEntry: Equatable {

    // MARK: Internal Type Methods

    //
    // Identity is deliberately excluded: two entries are equal here exactly when they carry the
    // same time, setting and extras, regardless of which `EntryID` each holds, so that two
    // tables with the same content compare equal.
    //
    internal static func == (lhs: Self,
                             rhs: Self) -> Bool {
        lhs.time == rhs.time && lhs.repeats(rhs)
    }
}

// MARK: - Sendable

extension HarpPedalTable.StoredEntry: Sendable {
}

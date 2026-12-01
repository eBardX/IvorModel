// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension HarpMuffleTable {

    // MARK: Internal Nested Types

    internal struct StoredEntry {

        // MARK: Internal Initializers

        //
        // `entryID` defaults to a fresh identity — the common case, a newly inserted or
        // decoded entry. Passing one explicitly keeps an existing identity across a content
        // change: a move, an update, or a transform.
        //
        internal init(entryID: EntryID = EntryID(),
                      time: TimeType,
                      muffle: HarpMuffle) {
            self.entryID = entryID
            self.muffle = muffle
            self.time = time
        }

        // MARK: Internal Instance Properties

        internal let entryID: EntryID
        internal let muffle: HarpMuffle
        internal let time: TimeType
    }
}

// MARK: -

extension HarpMuffleTable.StoredEntry {

    // MARK: Internal Instance Methods

    internal func moved(to time: TimeType) -> Self {
        Self(entryID: entryID,
             time: time,
             muffle: muffle)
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

        self.init(time: time,
                  muffle: muffle)
    }

    // MARK: Internal Instance Methods

    internal func encode(to encoder: any Encoder) throws {
        var container = encoder.unkeyedContainer()

        try container.encode(time)
        try container.encode(muffle)
    }
}

// MARK: - Equatable

extension HarpMuffleTable.StoredEntry: Equatable {

    // MARK: Internal Type Methods

    //
    // Identity is deliberately excluded: two entries are equal here exactly when they carry the
    // same time and muffle, regardless of which `EntryID` each holds. This is what lets
    // `insert`'s exact-duplicate check work.
    //
    internal static func == (lhs: Self,
                             rhs: Self) -> Bool {
        (lhs.time, lhs.muffle) == (rhs.time, rhs.muffle)
    }
}

// MARK: - Sendable

extension HarpMuffleTable.StoredEntry: Sendable {
}

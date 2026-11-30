// © 2026 John Gary Pusey (see LICENSE.md)

extension HarpPedalTable {

    // MARK: Public Instance Methods

    /// Removes the entries that repeat the setting in force before them, which change no
    /// pedal.
    ///
    /// An entry that carries extras is never removed. The first entry is always kept, since it
    /// sets every pedal.
    ///
    /// - Returns:  The identities of the removed entries, in table order.
    @discardableResult
    public mutating func simplify() -> [EntryID] {
        var kept: [StoredEntry] = []
        var removedEntryIDs: [EntryID] = []

        for entry in entries {
            if entry.extras == nil,
               kept.last?.pedals == entry.pedals {
                removedEntryIDs.append(entry.entryID)
            } else {
                kept.append(entry)
            }
        }

        entries = kept

        return removedEntryIDs
    }
}

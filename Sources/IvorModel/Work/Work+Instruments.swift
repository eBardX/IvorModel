// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

extension Work {

    // MARK: Public Instance Properties

    /// The instrument definition that plays wherever an instrument table leaves a gap.
    public var defaultInstrument: Instrument {
        //
        // Can't fail: the default is always one of the work's instruments.
        //
        instruments[defaultInstrumentID] ?? .vanilla
    }

    /// For each instrument definition some part plays at some point, the IDs of the parts that
    /// play it. A gap in a table counts as the default instrument. Definitions no part plays are
    /// left out.
    public var partsByInstrument: [InstrumentID: Set<PartID>] {
        content.body.partIDsByInstrument(resolvingGapsTo: defaultInstrumentID)
    }

    // MARK: Public Instance Methods

    /// Adds an instrument definition to this work under a fresh identity.
    ///
    /// - Parameter instrument: The definition to add.
    ///
    /// - Returns:  The identity of the added definition.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    @discardableResult
    public mutating func addInstrument(_ instrument: Instrument) throws(Error) -> InstrumentID {
        try ensureUnlocked()

        let instrumentID = InstrumentID()

        instruments[instrumentID] = instrument

        return instrumentID
    }

    /// Returns the instrument definition with the given identity.
    ///
    /// - Parameter instrumentID:   The identity of the definition.
    ///
    /// - Returns:  The definition, or `nil` if this work has none with `instrumentID`.
    public func instrument(_ instrumentID: InstrumentID) -> Instrument? {
        instruments[instrumentID]
    }

    /// Returns the instrument definition a part, or one of its strands, plays at the given time.
    ///
    /// - Parameter part:   A part of this work.
    /// - Parameter strand: One of `part`’s strands, to read the instrument table it uses, or
    ///                     `nil` to read the part’s own. Defaults to `nil`.
    /// - Parameter time:   The time at which to query the instrument.
    ///
    /// - Returns:  The definition in effect, which is ``defaultInstrument`` in a gap.
    public func instrument<T, P>(in part: Part<T, P>,
                                 strand: Strand<T, P>? = nil,
                                 at time: T) -> Instrument {
        instruments[instrumentID(in: part,
                                 strand: strand,
                                 at: time)] ?? defaultInstrument
    }

    /// Returns the identity of an instrument definition of this work equal to the given one in
    /// every field, the name included.
    ///
    /// Use it to reuse a definition instead of adding a duplicate.
    ///
    /// - Parameter instrument: The definition to look for.
    ///
    /// - Returns:  The identity of an equal definition, or `nil` if this work has none. If it has
    ///             several, the one whose identity sorts first.
    public func instrumentID(equalTo instrument: Instrument) -> InstrumentID? {
        instruments
            .filter { $0.value == instrument }
            .keys
            .min { $0.stringValue < $1.stringValue }
    }

    /// Returns the identity of the instrument definition a part, or one of its strands, plays at
    /// the given time.
    ///
    /// - Parameter part:   A part of this work.
    /// - Parameter strand: One of `part`’s strands, to read the instrument table it uses, or
    ///                     `nil` to read the part’s own. Defaults to `nil`.
    /// - Parameter time:   The time at which to query the instrument.
    ///
    /// - Returns:  The identity in effect, which is ``defaultInstrumentID`` in a gap.
    public func instrumentID<T, P>(in part: Part<T, P>,
                                   strand: Strand<T, P>? = nil,
                                   at time: T) -> InstrumentID {
        let table = strand.map { part.instrumentTable(for: $0) } ?? part.instrumentTable

        return resolvedInstrumentID(table[time])
    }

    /// Returns the identities of every instrument definition a part plays, through the instrument
    /// table each of its strands uses, each once. A gap in a table counts as
    /// ``defaultInstrumentID``.
    ///
    /// - Parameter part:   A part of this work.
    ///
    /// - Returns:  The identities, in strand order, then in order of first use; never empty.
    public func instrumentIDs(playedBy part: Part<some Any, some Any>) -> [InstrumentID] {
        part.instrumentIDs(resolvingGapsTo: defaultInstrumentID)
    }

    /// Returns the identities of every instrument definition an instrument table plays, each once,
    /// in order of first use. A gap in the table counts as ``defaultInstrumentID``.
    ///
    /// - Parameter table:  An instrument table of this work.
    ///
    /// - Returns:  The identities, never empty.
    public func instrumentIDs(playedBy table: InstrumentTable<some Any>) -> [InstrumentID] {
        table.instrumentIDs(resolvingGapsTo: defaultInstrumentID)
    }

    /// Edits the instrument definition with the given identity in place.
    ///
    /// The identity itself can’t change: `body` is passed the definition, not its key.
    ///
    /// - Parameter instrumentID:   The identity of the definition to edit.
    /// - Parameter body:           A closure that edits the definition it is passed.
    ///
    /// - Returns:  The value returned by `body`.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownInstrumentID(_:)`` if this work has no definition with
    ///             `instrumentID`.
    @discardableResult
    public mutating func modifyInstrument<R>(_ instrumentID: InstrumentID,
                                             _ body: (inout Instrument) -> R) throws(Error) -> R {
        try ensureUnlocked()

        guard var instrument = instruments[instrumentID]
        else { throw Error.unknownInstrumentID(instrumentID) }

        let result = body(&instrument)

        instruments[instrumentID] = instrument

        return result
    }

    /// Removes the instrument definition with the given identity, and every realization’s
    /// assignments for it.
    ///
    /// - Parameter instrumentID:   The identity of the definition to remove.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownInstrumentID(_:)`` if this work has no definition with
    ///             `instrumentID`; ``Work/Error/defaultInstrumentNotRemovable(_:)`` if it is
    ///             the default; ``Work/Error/instrumentInUse(_:)`` if an instrument table refers
    ///             to it.
    public mutating func removeInstrument(_ instrumentID: InstrumentID) throws(Error) {
        try ensureUnlocked()

        guard instruments[instrumentID] != nil
        else { throw Error.unknownInstrumentID(instrumentID) }

        guard instrumentID != defaultInstrumentID
        else { throw Error.defaultInstrumentNotRemovable(instrumentID) }

        guard !content.body.referencedInstrumentIDs.contains(instrumentID)
        else { throw Error.instrumentInUse(instrumentID) }

        instruments[instrumentID] = nil

        _removeAssignments(for: instrumentID)
    }

    /// Replaces one instrument definition with another wherever an instrument table refers to it,
    /// then removes it, with every realization’s assignments for it.
    ///
    /// Entries that become exact duplicates of one another collapse, as in
    /// ``InstrumentTable/update(entryID:instrumentID:extras:)``. Replacing a definition with
    /// itself changes nothing.
    ///
    /// - Parameter instrumentID:   The identity of the definition to replace.
    /// - Parameter replacementID:  The identity of the definition to refer to instead.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownInstrumentID(_:)`` if this work has no definition with
    ///             `instrumentID` or `replacementID`;
    ///             ``Work/Error/defaultInstrumentNotRemovable(_:)`` if `instrumentID` is the
    ///             default.
    public mutating func replaceInstrument(_ instrumentID: InstrumentID,
                                           with replacementID: InstrumentID) throws(Error) {
        try ensureUnlocked()

        for knownID in [instrumentID, replacementID] where instruments[knownID] == nil {
            throw Error.unknownInstrumentID(knownID)
        }

        guard instrumentID != replacementID
        else { return }

        guard instrumentID != defaultInstrumentID
        else { throw Error.defaultInstrumentNotRemovable(instrumentID) }

        var body = content.body

        body.replaceInstrumentID(instrumentID,
                                 with: replacementID)

        content.body = body
        instruments[instrumentID] = nil

        _removeAssignments(for: instrumentID)
    }

    /// Returns the identity a table’s entry plays: the entry’s own, or ``defaultInstrumentID`` for
    /// a gap.
    ///
    /// - Parameter instrumentID:   An identity read from an instrument table, or `nil` for a gap.
    ///
    /// - Returns:  `instrumentID`, or ``defaultInstrumentID`` if it is `nil`.
    public func resolvedInstrumentID(_ instrumentID: InstrumentID?) -> InstrumentID {
        instrumentID ?? defaultInstrumentID
    }

    /// Makes the instrument definition with the given identity this work’s default.
    ///
    /// - Parameter instrumentID:   The identity of the definition.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/unknownInstrumentID(_:)`` if this work has no definition with
    ///             `instrumentID`.
    public mutating func setDefaultInstrument(_ instrumentID: InstrumentID) throws(Error) {
        try ensureUnlocked()

        guard instruments[instrumentID] != nil
        else { throw Error.unknownInstrumentID(instrumentID) }

        defaultInstrumentID = instrumentID
    }

    /// Returns the transposition of the instrument definition a part, or one of its strands,
    /// plays at the given time.
    ///
    /// This is the instrument’s own, whatever clef the part is written in. For how the part is
    /// written, or for many lookups, use a ``WrittenPitchMap`` instead.
    ///
    /// - Parameter part:   A part of this work.
    /// - Parameter strand: One of `part`’s strands, to read the instrument table it uses, or
    ///                     `nil` to read the part’s own. Defaults to `nil`.
    /// - Parameter time:   The time at which to query the transposition.
    ///
    /// - Returns:  The transposition, or `nil` if the instrument in effect sounds as written.
    public func transposition<T, P>(in part: Part<T, P>,
                                    strand: Strand<T, P>? = nil,
                                    at time: T) -> Instrument.Transposition? {
        instrument(in: part,
                   strand: strand,
                   at: time).profile.transposition
    }

    // MARK: Private Instance Methods

    private mutating func _removeAssignments(for instrumentID: InstrumentID) {
        for index in realizations.indices {
            realizations[index].removeAssignments(for: instrumentID)
        }
    }
}

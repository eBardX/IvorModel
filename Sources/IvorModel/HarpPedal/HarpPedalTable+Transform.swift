// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import XestiNumbers

extension HarpPedalTable {

    // MARK: Public Instance Methods

    /// Augments entry times by a rational factor.
    ///
    /// If an augmented entry lands on the time of an entry that isn’t augmented, the one later
    /// in table order is kept.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to stretch the selected entry times.
    /// - Parameter anchor:     The low time bound to stretch times relative to. `nil` resolves to
    ///                         the table’s own range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to augment, or `nil` to augment every
    ///                         entry in the table.
    ///
    /// - Throws:   ``HarpPedalTable/Error/invalidAugmentationFactor(_:)`` if `factor` is not a
    ///             rational number ≥ 1; ``HarpPedalTable/Error/invalidAnchor`` if `anchor` is
    ///             later than the low bound of the entries being augmented; otherwise,
    ///             ``HarpPedalTable/Error/augmentFailure(_:)`` if an entry cannot be augmented.
    public mutating func augment(by factor: Number,
                                 anchor: TimeType? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidAugmentationFactor(factor) }

        guard !entries.isEmpty,
              factor > 1,
              let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let loTime = try _resolvedLowerBound(anchor, containing: selectedRange)

        try _retime(entryIDs: entryIDs) { time throws(Error) in
            guard let result = loTime.duration(to: time),
                  let duration = result.duration.multiplied(by: factor),
                  let newTime = loTime.moved(by: DirectedDuration(duration: duration,
                                                                  direction: result.direction))
            else { throw Error.augmentFailure(time) }

            return newTime
        }
    }

    /// Diminishes entry times by a rational factor.
    ///
    /// Entries brought to one time keep only the one later in table order, since its setting is
    /// the one in force from then on.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to compress the selected entry
    ///                         times.
    /// - Parameter anchor:     The low time bound to compress times relative to. `nil` resolves to
    ///                         the table’s own range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to diminish, or `nil` to diminish
    ///                         every entry in the table.
    ///
    /// - Throws:   ``HarpPedalTable/Error/invalidDiminutionFactor(_:)`` if `factor` is not a
    ///             rational number ≥ 1; ``HarpPedalTable/Error/invalidAnchor`` if `anchor` is
    ///             later than the low bound of the entries being diminished; otherwise,
    ///             ``HarpPedalTable/Error/diminishFailure(_:)`` if an entry cannot be
    ///             diminished.
    public mutating func diminish(by factor: Number,
                                  anchor: TimeType? = nil,
                                  entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidDiminutionFactor(factor) }

        guard !entries.isEmpty,
              factor > 1,
              let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let loTime = try _resolvedLowerBound(anchor, containing: selectedRange)

        try _retime(entryIDs: entryIDs) { time throws(Error) in
            guard let result = loTime.duration(to: time),
                  let duration = result.duration.divided(by: factor),
                  let newTime = loTime.moved(by: DirectedDuration(duration: duration,
                                                                  direction: result.direction))
            else { throw Error.diminishFailure(time) }

            return newTime
        }
    }

    /// Moves entry times by a directed duration.
    ///
    /// If a moved entry lands on the time of an entry that isn’t moved, the one later in table
    /// order is kept.
    ///
    /// - Parameter directedDuration:   The directed duration by which to move the selected entry
    ///                                 times.
    /// - Parameter entryIDs:           The identities of the entries to move, or `nil` to move
    ///                                 every entry in the table.
    ///
    /// - Throws:   ``HarpPedalTable/Error/moveFailure(_:)`` if an entry cannot be moved.
    public mutating func move(by directedDuration: DirectedDuration<TimeType.DurationType>,
                              entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard !entries.isEmpty,
              !directedDuration.duration.isZero
        else { return }

        try _retime(entryIDs: entryIDs) { time throws(Error) in
            guard let newTime = time.moved(by: directedDuration)
            else { throw Error.moveFailure(time) }

            return newTime
        }
    }

    /// Reverses the order of settings within a time range.
    ///
    /// Each entry is a step: its setting holds until the next entry. So reversing mirrors the
    /// stretch each selected entry governs — up to the next selected entry, or to the range’s
    /// upper bound — and moves the entry to that stretch’s new start. A setting at 0 and
    /// another at 4, reversed within 0…8, gives the second at 0 and the first at 4. The stretch
    /// before the first selected entry, which holds the setting of the entry before it, moves
    /// to the end of the range, and a new entry with that setting begins it there. (When no
    /// entry comes before, the part isn’t pedaled there, so there’s nothing to begin it with,
    /// and the last mirrored setting runs on over it.) The setting after the range isn’t
    /// restored, just as ``PedalTable``’s reverse doesn’t restore its level.
    ///
    /// - Parameter timeRange:  The time range to mirror entry times around. `nil` resolves to the
    ///                         table’s own time range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own time range.
    /// - Parameter entryIDs:   The identities of the entries to reverse, or `nil` to reverse every
    ///                         entry in the table.
    ///
    /// - Throws:   ``HarpPedalTable/Error/invalidAnchor`` if `timeRange` does not contain the
    ///             time range of the entries being reversed; otherwise,
    ///             ``HarpPedalTable/Error/reverseFailure(_:)`` if an entry cannot be reversed.
    public mutating func reverse(within timeRange: ClosedRange<TimeType>? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let anchorRange = try _resolvedRange(timeRange, containing: selectedRange)
        let selectedIndices = entries.indices.filter { Self._isSelected(entries[$0], entryIDs) }

        guard let firstIndex = selectedIndices.first
        else { return }

        var newEntries = entries

        for (pos, idx) in selectedIndices.enumerated() {
            let entry = entries[idx]
            let stretchEnd = pos + 1 < selectedIndices.count ? entries[selectedIndices[pos + 1]].time : anchorRange.upperBound

            guard let newTime = Self._mirrored(stretchEnd, within: anchorRange)
            else { throw Error.reverseFailure(entry.time) }

            newEntries[idx] = entry.moved(to: newTime)
        }

        //
        // Mirroring reverses the selected entries' order in time, so reverse their order in the
        // array too. Then, where a stretch of no length mirrors to the same time as the stretch
        // after it, the entry that holds for longer comes later, and survives `resolved(_:)`.
        //
        let reversedEntries = selectedIndices.reversed().map { newEntries[$0] }

        for (idx, entry) in zip(selectedIndices, reversedEntries) {
            newEntries[idx] = entry
        }

        //
        // The stretch before the first selected entry ends up last in the range. Appended last,
        // its new entry wins over any other at its time.
        //
        let firstTime = entries[firstIndex].time

        if firstTime > anchorRange.lowerBound,
           firstIndex > entries.startIndex {
            guard let newTime = Self._mirrored(firstTime, within: anchorRange)
            else { throw Error.reverseFailure(firstTime) }

            newEntries.append(StoredEntry(time: newTime,
                                          pedals: entries[firstIndex - 1].pedals,
                                          extras: nil))
        }

        self = Self(entries: Self.resolved(newEntries))
    }

    // MARK: Private Type Methods

    private static func _isSelected(_ entry: StoredEntry,
                                    _ entryIDs: Set<EntryID>?) -> Bool {
        entryIDs?.contains(entry.entryID) ?? true
    }

    //
    // `time` mirrored within `range`: as far after its lower bound as `time` is before its
    // upper bound.
    //
    private static func _mirrored(_ time: TimeType,
                                  within range: ClosedRange<TimeType>) -> TimeType? {
        guard let dirDur = time.duration(to: range.upperBound)
        else { return nil }

        return range.lowerBound.moved(by: dirDur)
    }

    // MARK: Private Instance Methods

    //
    // `nil` resolves to `containing` (the selected entries' own range). A caller-supplied anchor
    // must be no later than that range's low bound.
    //
    private func _resolvedLowerBound(_ anchor: TimeType?,
                                     containing selectedRange: ClosedRange<TimeType>) throws(Error) -> TimeType {
        guard let anchor
        else { return selectedRange.lowerBound }

        guard anchor <= selectedRange.lowerBound
        else { throw Error.invalidAnchor }

        return anchor
    }

    //
    // `nil` resolves to `selectedRange`. A caller-supplied range must fully contain it.
    //
    private func _resolvedRange(_ anchorRange: ClosedRange<TimeType>?,
                                containing selectedRange: ClosedRange<TimeType>) throws(Error) -> ClosedRange<TimeType> {
        guard let anchorRange
        else { return selectedRange }

        guard anchorRange.lowerBound <= selectedRange.lowerBound,
              anchorRange.upperBound >= selectedRange.upperBound
        else { throw Error.invalidAnchor }

        return anchorRange
    }

    //
    // Gives each selected entry the time `transform` returns, then restores one entry per time.
    //
    private mutating func _retime(entryIDs: Set<EntryID>?,
                                  _ transform: (TimeType) throws(Error) -> TimeType) throws(Error) {
        var newEntries = entries

        for (idx, entry) in entries.enumerated() where Self._isSelected(entry, entryIDs) {
            newEntries[idx] = try entry.moved(to: transform(entry.time))
        }

        self = Self(entries: Self.resolved(newEntries))
    }

    //
    // `entries` is always kept sorted by time, so the first and last elements of any
    // (order-preserving) subsequence of it bound that subsequence's time range.
    //
    private func _selectedTimeRange(entryIDs: Set<EntryID>?) -> ClosedRange<TimeType>? {
        let selected = entries.filter { Self._isSelected($0, entryIDs) }

        guard let first = selected.first,
              let last = selected.last
        else { return nil }

        return first.time...last.time
    }
}

// MARK: -

extension HarpPedalTable where TimeType == ScoreTime {

    // MARK: Public Instance Methods

    /// Quantizes entry times to the nearest grid point defined by `quantizer`.
    ///
    /// Entries brought to one time keep only the one later in table order, since its setting is
    /// the one in force from then on.
    ///
    /// - Parameter quantizer:  The quantizer whose grid to snap entry times to.
    /// - Parameter entryIDs:   The identities of the entries to quantize, or `nil` to quantize
    ///                         every entry in the table.
    public mutating func quantize(using quantizer: ScoreQuantizer,
                                  entryIDs: Set<EntryID>? = nil) {
        var newEntries = entries

        for (idx, entry) in entries.enumerated() where entryIDs?.contains(entry.entryID) ?? true {
            newEntries[idx] = entry.moved(to: quantizer.quantize(entry.time))
        }

        self = Self(entries: Self.resolved(newEntries))
    }
}

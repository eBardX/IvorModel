// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import XestiNumbers

extension HarpMuffleTable {

    // MARK: Public Instance Methods

    /// Augments entry times by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to stretch the selected entry times.
    /// - Parameter anchor:     The low time bound to stretch times relative to. `nil` resolves to
    ///                         the selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to augment, or `nil` to augment every
    ///                         entry in the table.
    ///
    /// - Throws:   ``HarpMuffleTable/Error/invalidAugmentationFactor(_:)`` if `factor` is not a
    ///             rational number ≥ 1; ``HarpMuffleTable/Error/invalidAnchor`` if `anchor` is
    ///             later than the low bound of the entries being augmented; otherwise,
    ///             ``HarpMuffleTable/Error/augmentFailure(_:)`` if an entry cannot be augmented.
    public mutating func augment(by factor: Number,
                                 anchor: TimeType? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidAugmentationFactor(factor) }

        guard factor > 1
        else { return }

        try _scale(by: factor,
                   anchor: anchor,
                   entryIDs: entryIDs,
                   failure: Error.augmentFailure)
    }

    /// Diminishes entry times by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to compress the selected entry
    ///                         times.
    /// - Parameter anchor:     The low time bound to compress times relative to. `nil` resolves to
    ///                         the selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to diminish, or `nil` to diminish
    ///                         every entry in the table.
    ///
    /// - Throws:   ``HarpMuffleTable/Error/invalidDiminutionFactor(_:)`` if `factor` is not a
    ///             rational number ≥ 1; ``HarpMuffleTable/Error/invalidAnchor`` if `anchor` is
    ///             later than the low bound of the entries being diminished; otherwise,
    ///             ``HarpMuffleTable/Error/diminishFailure(_:)`` if an entry cannot be diminished.
    public mutating func diminish(by factor: Number,
                                  anchor: TimeType? = nil,
                                  entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidDiminutionFactor(factor) }

        guard factor > 1
        else { return }

        try _scale(by: 1 / factor,
                   anchor: anchor,
                   entryIDs: entryIDs,
                   failure: Error.diminishFailure)
    }

    /// Moves entry times by a directed duration.
    ///
    /// - Parameter directedDuration:   The directed duration by which to move the selected entry
    ///                                 times.
    /// - Parameter entryIDs:           The identities of the entries to move, or `nil` to move
    ///                                 every entry in the table.
    ///
    /// - Throws:   ``HarpMuffleTable/Error/moveFailure(_:)`` if an entry cannot be moved.
    public mutating func move(by directedDuration: DirectedDuration<TimeType.DurationType>,
                              entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard !entries.isEmpty,
              !directedDuration.duration.isZero
        else { return }

        var newEntries = entries

        for (idx, entry) in entries.enumerated() where Self._isSelected(entry, entryIDs) {
            guard let newTime = entry.time.moved(by: directedDuration)
            else { throw Error.moveFailure(entry.time) }

            newEntries[idx] = entry.moved(to: newTime)
        }

        entries = Self.resolved(newEntries)
    }

    /// Reverses the order of entries within a time range.
    ///
    /// Each muffle moves to its mirrored moment, and entries that share a time swap order.
    ///
    /// - Parameter timeRange:  The time range to mirror entries around. `nil` resolves to the
    ///                         selected entries’ own time range.
    /// - Parameter entryIDs:   The identities of the entries to reverse, or `nil` to reverse every
    ///                         entry in the table.
    ///
    /// - Throws:   ``HarpMuffleTable/Error/invalidAnchor`` if `timeRange` does not contain the
    ///             time range of the entries being reversed; otherwise,
    ///             ``HarpMuffleTable/Error/reverseFailure(_:)`` if an entry cannot be reversed.
    public mutating func reverse(within timeRange: ClosedRange<TimeType>? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let anchorRange = try _resolvedRange(timeRange, containing: selectedRange)
        let selectedIndices = entries.indices.filter { Self._isSelected(entries[$0], entryIDs) }
        var newEntries = entries

        for idx in selectedIndices {
            let entry = entries[idx]

            guard let dirDur = entry.time.duration(to: anchorRange.upperBound),
                  let newTime = anchorRange.lowerBound.moved(by: dirDur)
            else { throw Error.reverseFailure(entry.time) }

            newEntries[idx] = entry.moved(to: newTime)
        }

        //
        // Mirroring reverses the selected entries' order in time, so reverse their order in the
        // array too, so that entries sharing a time swap as well. The stable sort then merges
        // them back in among any unselected entries.
        //
        let reversedEntries = selectedIndices.reversed().map { newEntries[$0] }

        for (idx, entry) in zip(selectedIndices, reversedEntries) {
            newEntries[idx] = entry
        }

        entries = Self.resolved(newEntries)
    }

    // MARK: Private Type Methods

    private static func _isSelected(_ entry: StoredEntry,
                                    _ entryIDs: Set<EntryID>?) -> Bool {
        entryIDs?.contains(entry.entryID) ?? true
    }

    // MARK: Private Instance Methods

    //
    // `nil` resolves to `selectedRange`. A caller-supplied anchor must be no later than that
    // range's low bound.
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
    // Scales each selected entry's distance from the anchor by `factor` (> 1 to augment, < 1 to
    // diminish).
    //
    private mutating func _scale(by factor: Number,
                                 anchor: TimeType?,
                                 entryIDs: Set<EntryID>?,
                                 failure: (TimeType) -> Error) throws(Error) {
        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let loTime = try _resolvedLowerBound(anchor, containing: selectedRange)
        var newEntries = entries

        for (idx, entry) in entries.enumerated() where Self._isSelected(entry, entryIDs) {
            guard let result = loTime.duration(to: entry.time),
                  let duration = result.duration.multiplied(by: factor),
                  let newTime = loTime.moved(by: DirectedDuration(duration: duration,
                                                                  direction: result.direction))
            else { throw failure(entry.time) }

            newEntries[idx] = entry.moved(to: newTime)
        }

        entries = Self.resolved(newEntries)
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

extension HarpMuffleTable where TimeType == ScoreTime {

    // MARK: Public Instance Methods

    /// Quantizes entry times to the nearest grid point defined by `quantizer`.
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

        entries = Self.resolved(newEntries)
    }
}

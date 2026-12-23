// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import XestiNumbers

extension DynamicMap {

    // MARK: Public Instance Methods

    /// Augments entry times by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to stretch the selected entry times.
    /// - Parameter anchor:     The low time bound to stretch times relative to. `nil` resolves to
    ///                         the map’s own range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to augment, or `nil` to augment every
    ///                         entry in the map.
    ///
    /// - Throws:   ``DynamicMap/Error/invalidAugmentationFactor(_:)`` if `factor` is not a
    ///             rational number ≥ 1; ``DynamicMap/Error/invalidAnchor`` if `anchor` is later
    ///             than the low bound of the entries being augmented; otherwise,
    ///             ``DynamicMap/Error/augmentFailure(_:)`` if an entry cannot be augmented.
    public mutating func augment(by factor: Number,
                                 anchor: TimeType? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidAugmentationFactor(factor) }

        guard !entries.isEmpty,
              factor > 1
        else { return }

        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let loTime = try _resolvedLowerBound(anchor, containing: selectedRange)

        var newEntries = entries

        for (idx, entry) in entries.enumerated() {
            guard entryIDs?.contains(entry.entryID) ?? true
            else { continue }

            guard let result = loTime.duration(to: entry.time),
                  let duration = result.duration.multiplied(by: factor),
                  let newTime = loTime.moved(by: DirectedDuration(duration: duration,
                                                                  direction: result.direction))
            else { throw Error.augmentFailure(entry.time) }

            newEntries[idx] = StoredEntry(entryID: entry.entryID,
                                          time: newTime,
                                          dynamic: entry.dynamic,
                                          extras: entry.extras)
        }

        newEntries.sort()

        entries = newEntries
    }

    /// Diminishes entry times by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to compress the selected entry
    ///                         times.
    /// - Parameter anchor:     The low time bound to compress times relative to. `nil` resolves to
    ///                         the map’s own range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own range.
    /// - Parameter entryIDs:   The identities of the entries to diminish, or `nil` to diminish
    ///                         every entry in the map.
    ///
    /// - Throws:   ``DynamicMap/Error/invalidDiminutionFactor(_:)`` if `factor` is not a rational
    ///             number ≥ 1; ``DynamicMap/Error/invalidAnchor`` if `anchor` is later than the
    ///             low bound of the entries being diminished; otherwise,
    ///             ``DynamicMap/Error/diminishFailure(_:)`` if an entry cannot be diminished.
    public mutating func diminish(by factor: Number,
                                  anchor: TimeType? = nil,
                                  entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidDiminutionFactor(factor) }

        guard !entries.isEmpty,
              factor > 1
        else { return }

        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let loTime = try _resolvedLowerBound(anchor, containing: selectedRange)

        var newEntries = entries

        for (idx, entry) in entries.enumerated() {
            guard entryIDs?.contains(entry.entryID) ?? true
            else { continue }

            guard let result = loTime.duration(to: entry.time),
                  let duration = result.duration.divided(by: factor),
                  let newTime = loTime.moved(by: DirectedDuration(duration: duration,
                                                                  direction: result.direction))
            else { throw Error.diminishFailure(entry.time) }

            newEntries[idx] = StoredEntry(entryID: entry.entryID,
                                          time: newTime,
                                          dynamic: entry.dynamic,
                                          extras: entry.extras)
        }

        newEntries.sort()

        entries = newEntries
    }

    /// Moves entry times by a directed duration.
    ///
    /// - Parameter directedDuration:   The directed duration by which to move the selected entry
    ///                                 times.
    /// - Parameter entryIDs:           The identities of the entries to move, or `nil` to move
    ///                                 every entry in the map.
    ///
    /// - Throws:   ``DynamicMap/Error/moveFailure(_:)`` if an entry cannot be moved.
    public mutating func move(by directedDuration: DirectedDuration<TimeType.DurationType>,
                              entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard !entries.isEmpty,
              !directedDuration.duration.isZero
        else { return }

        var newEntries = entries

        for (idx, entry) in entries.enumerated() {
            guard entryIDs?.contains(entry.entryID) ?? true
            else { continue }

            guard let newTime = entry.time.moved(by: directedDuration)
            else { throw Error.moveFailure(entry.time) }

            newEntries[idx] = StoredEntry(entryID: entry.entryID,
                                          time: newTime,
                                          dynamic: entry.dynamic,
                                          extras: entry.extras)
        }

        newEntries.sort()

        entries = newEntries
    }

    /// Reverses the order of entries within a time range.
    ///
    /// A ramp is reversed by its endpoints only. Its curve isn’t flipped: the reversed ramp is
    /// interpolated just as a ramp written in that direction would be, so a crescendo becomes a
    /// diminuendo like any other, not the crescendo run backwards in time.
    ///
    /// - Parameter timeRange:  The time range to mirror entry times around. `nil` resolves to the
    ///                         map’s own time range, or — when `entryIDs` is non-`nil` — the
    ///                         selected entries’ own time range.
    /// - Parameter entryIDs:   The identities of the entries to reverse, or `nil` to reverse every
    ///                         entry in the map.
    ///
    /// - Throws:   ``DynamicMap/Error/invalidAnchor`` if `timeRange` does not contain the time
    ///             range of the entries being reversed; otherwise,
    ///             ``DynamicMap/Error/reverseFailure(_:)`` if an entry cannot be reversed.
    public mutating func reverse(within timeRange: ClosedRange<TimeType>? = nil,
                                 entryIDs: Set<EntryID>? = nil) throws(Error) {
        guard !entries.isEmpty
        else { return }

        guard let selectedRange = _selectedTimeRange(entryIDs: entryIDs)
        else { return }

        let anchorRange = try _resolvedRange(timeRange, containing: selectedRange)
        let hiTime = anchorRange.upperBound
        let loTime = anchorRange.lowerBound

        var newEntries = entries

        for (idx, entry) in entries.enumerated() {
            guard entryIDs?.contains(entry.entryID) ?? true
            else { continue }

            guard let dirDur = entry.time.duration(to: hiTime),
                  let newTime = loTime.moved(by: dirDur)
            else { throw Error.reverseFailure(entry.time) }

            newEntries[idx] = StoredEntry(entryID: entry.entryID,
                                          time: newTime,
                                          dynamic: entry.dynamic,
                                          extras: entry.extras)
        }

        //
        // Mirroring reverses the selected entries' order in time, so reverse their order in the
        // array too. Entries that share a time (a step: the old value, then the new) must swap
        // as well, or the step comes out backwards. The stable sort then merges them back in
        // among any unselected entries.
        //
        let selectedIndices = entries.indices.filter { entryIDs?.contains(entries[$0].entryID) ?? true }
        let reversedEntries = selectedIndices.reversed().map { newEntries[$0] }

        for (idx, entry) in zip(selectedIndices, reversedEntries) {
            newEntries[idx] = entry
        }

        newEntries.sort()

        entries = newEntries
    }

    // MARK: Private Instance Methods

    //
    // `nil` resolves to `containing` (the selected entries' own range) — safe by construction,
    // since it's derived from the very entries being operated on. A caller-supplied anchor must be
    // no later than that range's low bound, or the stretch it pivots would be applied against
    // entries it doesn't actually bound.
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
    // `nil` resolves to `selectedRange` — safe by construction, since it's derived from the very
    // entries being operated on. A caller-supplied range must fully contain `selectedRange`, or
    // the mirror it pivots around would reflect entries it doesn't actually bound.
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
    // `entries` is always kept sorted by time, so the first and last elements of any
    // (order-preserving) subsequence of it bound that subsequence's time range.
    //
    private func _selectedTimeRange(entryIDs: Set<EntryID>?) -> ClosedRange<TimeType>? {
        let selected = entryIDs.map { ids in entries.filter { ids.contains($0.entryID) } } ?? entries

        guard let first = selected.first,
              let last = selected.last
        else { return nil }

        return first.time...last.time
    }
}

// MARK: -

extension DynamicMap where TimeType == ScoreTime {

    // MARK: Public Instance Methods

    /// Quantizes entry times to the nearest grid point defined by `quantizer`.
    ///
    /// Unlike `augment`/`diminish`/`move`/`reverse`, this never throws — an already-built
    /// `ScoreQuantizer` has already had its factors validated, so there is nothing left for
    /// this call to fail on, and snapping an entry to a grid point can never overflow the way a
    /// relative move can.
    ///
    /// - Parameter quantizer:  The quantizer whose grid to snap entry times to.
    /// - Parameter entryIDs:   The identities of the entries to quantize, or `nil` to quantize
    ///                         every entry in the map.
    public mutating func quantize(using quantizer: ScoreQuantizer,
                                  entryIDs: Set<EntryID>? = nil) {
        guard !entries.isEmpty
        else { return }

        for (idx, entry) in entries.enumerated() {
            guard entryIDs?.contains(entry.entryID) ?? true
            else { continue }

            entries[idx] = StoredEntry(entryID: entry.entryID,
                                       time: quantizer.quantize(entry.time),
                                       dynamic: entry.dynamic,
                                       extras: entry.extras)
        }

        entries.sort()
    }
}

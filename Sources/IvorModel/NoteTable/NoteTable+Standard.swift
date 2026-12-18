// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning
public import XestiNumbers

private import XestiTools

extension NoteTable {

    // MARK: Public Instance Methods

    /// Augments note attack times and durations by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to stretch the selected note timings.
    /// - Parameter anchor:     The low time bound to stretch attack times relative to. `nil`
    ///                         resolves to the table’s own range, or — when `noteIDs` is non-`nil`
    ///                         — the selected notes’ own range.
    /// - Parameter noteIDs:    The identities of the notes to augment, or `nil` to augment every
    ///                         note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/invalidAugmentationFactor(_:)`` if `factor` is not a rational
    ///             number ≥ 1; ``NoteTable/Error/invalidAnchor`` if `anchor` is later than the low
    ///             bound of the notes being augmented; otherwise,
    ///             ``NoteTable/Error/augmentFailure(_:_:_:_:)`` if a note cannot be augmented.
    public mutating func augment(by factor: Number,
                                 anchor: TimeType? = nil,
                                 noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidAugmentationFactor(factor) }

        guard !notes.isEmpty,
              factor > 1
        else { return }

        guard let selectedRange = selectedTimeRange(noteIDs: noteIDs)
        else { return }

        let loAttack = try _resolvedLowerBound(anchor, containing: selectedRange)

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            guard let result = loAttack.duration(to: note.attack),
                  let duration = result.duration.multiplied(by: factor),
                  let newAttack = loAttack.moved(by: DirectedDuration(duration: duration,
                                                                      direction: result.direction)),
                  let newDuration = note.duration.multiplied(by: factor),
                  let newOrnamentation = Self._scaled(note.ornamentation, by: factor)
            else { throw Error.augmentFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: newAttack,
                                       duration: newDuration,
                                       startPitch: note.startPitch,
                                       endPitch: note.endPitch,
                                       extras: note.extras,
                                       ornamentation: newOrnamentation)
        }

        newNotes.sort()

        notes = newNotes

        timeRange = Self.timeRange(in: notes)
    }

    /// Diminishes note attack times and durations by a rational factor.
    ///
    /// - Parameter factor:     A rational number ≥ 1 by which to compress the selected note
    ///                         timings.
    /// - Parameter anchor:     The low time bound to compress attack times relative to. `nil`
    ///                         resolves to the table’s own range, or — when `noteIDs` is non-`nil`
    ///                         — the selected notes’ own range.
    /// - Parameter noteIDs:    The identities of the notes to diminish, or `nil` to diminish every
    ///                         note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/invalidDiminutionFactor(_:)`` if `factor` is not a rational
    ///             number ≥ 1; ``NoteTable/Error/invalidAnchor`` if `anchor` is later than the low
    ///             bound of the notes being diminished; otherwise,
    ///             ``NoteTable/Error/diminishFailure(_:_:_:_:)`` if a note cannot be diminished.
    public mutating func diminish(by factor: Number,
                                  anchor: TimeType? = nil,
                                  noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard factor.isRational,
              factor >= 1
        else { throw Error.invalidDiminutionFactor(factor) }

        guard !notes.isEmpty,
              factor > 1
        else { return }

        guard let selectedRange = selectedTimeRange(noteIDs: noteIDs)
        else { return }

        let loAttack = try _resolvedLowerBound(anchor, containing: selectedRange)

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            guard let result = loAttack.duration(to: note.attack),
                  let duration = result.duration.divided(by: factor),
                  let newAttack = loAttack.moved(by: DirectedDuration(duration: duration,
                                                                      direction: result.direction)),
                  let newDuration = note.duration.divided(by: factor),
                  let newOrnamentation = Self._scaled(note.ornamentation, by: 1 / factor)
            else { throw Error.diminishFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: newAttack,
                                       duration: newDuration,
                                       startPitch: note.startPitch,
                                       endPitch: note.endPitch,
                                       extras: note.extras,
                                       ornamentation: newOrnamentation)
        }

        newNotes.sort()

        notes = newNotes

        timeRange = Self.timeRange(in: notes)
    }

    /// Inverts note pitches around a pitch range.
    ///
    /// - Parameter pitchRange: The pitch range to invert pitches around. `nil` resolves to the
    ///                         table’s own pitch range, or — when `noteIDs` is non-`nil` — the
    ///                         selected notes’ own pitch range.
    /// - Parameter noteIDs:    The identities of the notes to invert, or `nil` to invert every
    ///                         note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/invalidAnchor`` if `pitchRange` does not contain the pitch
    ///             range of the notes being inverted; otherwise,
    ///             ``NoteTable/Error/invertFailure(_:_:_:_:)`` if a note cannot be inverted.
    public mutating func invert(around pitchRange: ClosedRange<PitchType>? = nil,
                                noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard !notes.isEmpty
        else { return }

        guard let selectedRange = selectedPitchRange(noteIDs: noteIDs)
        else { return }

        let anchorRange = try _resolvedRange(pitchRange, containing: selectedRange)
        let hiPitch = anchorRange.upperBound
        let loPitch = anchorRange.lowerBound

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            let invert = { (pitch: PitchType) -> PitchType? in
                pitch.interval(to: hiPitch).flatMap(loPitch.transposed(by:))
            }

            guard let newStartPitch = invert(note.startPitch),
                  let newEndPitch = invert(note.endPitch),
                  let newOrnamentation = Self._mapped(note.ornamentation, invert)
            else { throw Error.invertFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            //
            // An inversion mirrors the written partner to the other side of the note, so the
            // partner's side flips with it (see `Ornament.flippingPartnerSide()`).
            //
            let invertedOrnamentation = newOrnamentation.map {
                Ornamentation(graceBefore: $0.graceBefore,
                              graceAfter: $0.graceAfter,
                              ornament: $0.ornament?.flippingPartnerSide(),
                              arpeggio: $0.arpeggio,
                              fermata: $0.fermata)
            }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: note.attack,
                                       duration: note.duration,
                                       startPitch: newStartPitch,
                                       endPitch: newEndPitch,
                                       extras: note.extras,
                                       ornamentation: Self.fittingPartner(invertedOrnamentation,
                                                                          startPitch: newStartPitch))
        }

        newNotes.sort()

        notes = newNotes

        self.pitchRange = Self.pitchRange(in: notes)
    }

    /// Moves note attack times by a directed duration.
    ///
    /// - Parameter directedDuration:   The directed duration by which to move the selected note
    ///                                 attack times.
    /// - Parameter noteIDs:            The identities of the notes to move, or `nil` to move every
    ///                                 note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/moveFailure(_:_:_:_:)`` if a note cannot be moved.
    public mutating func move(by directedDuration: DirectedDuration<DurationType>,
                              noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard !notes.isEmpty,
              !directedDuration.duration.isZero
        else { return }

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            guard let newAttack = note.attack.moved(by: directedDuration)
            else { throw Error.moveFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: newAttack,
                                       duration: note.duration,
                                       startPitch: note.startPitch,
                                       endPitch: note.endPitch,
                                       extras: note.extras,
                                       ornamentation: note.ornamentation)
        }

        newNotes.sort()

        notes = newNotes

        timeRange = Self.timeRange(in: notes)
    }

    /// Reverses the order of notes within a time range.
    ///
    /// The reversed passage is a mirror image: a glide runs from its old end pitch to its old
    /// start pitch, a slur starts on the note that ended it, and a breath mark stays in the gap
    /// between the same notes — so it moves to the reversed notes that now come just before its
    /// note, or stays on its note when no reversed note comes before it. Every other extra,
    /// including a note’s attack and release velocities, stays on its note unchanged.
    ///
    /// - Parameter timeRange:  The time range to mirror attack times around. `nil` resolves to
    ///                         the table’s own time range, or — when `noteIDs` is non-`nil` — the
    ///                         selected notes’ own time range.
    /// - Parameter noteIDs:    The identities of the notes to reverse, or `nil` to reverse every
    ///                         note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/invalidAnchor`` if `timeRange` does not contain the time range
    ///             of the notes being reversed; otherwise,
    ///             ``NoteTable/Error/reverseFailure(_:_:_:_:)`` if a note cannot be reversed.
    public mutating func reverse(within timeRange: ClosedRange<TimeType>? = nil,
                                 noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard !notes.isEmpty
        else { return }

        guard let selectedRange = selectedTimeRange(noteIDs: noteIDs)
        else { return }

        let anchorRange = try _resolvedRange(timeRange, containing: selectedRange)
        let hiTime = anchorRange.upperBound
        let loTime = anchorRange.lowerBound

        var breathMarkIDs: Set<NoteID> = []

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            if note.extras?.contains(.breathMark) ?? false {
                breathMarkIDs.insert(note.noteID)
            }

            guard let dirDur = note.release.duration(to: hiTime),
                  let newAttack = loTime.moved(by: dirDur)
            else { throw Error.reverseFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: newAttack,
                                       duration: note.duration,
                                       startPitch: note.endPitch,
                                       endPitch: note.startPitch,
                                       extras: Self._reversedExtras(note.extras),
                                       ornamentation: note.ornamentation?.reversed())
        }

        newNotes.sort()

        notes = newNotes

        _moveBreathMarks(from: breathMarkIDs,
                         noteIDs: noteIDs)

        self.timeRange = Self.timeRange(in: notes)
    }

    /// Transposes note pitches by a directed interval.
    ///
    /// - Parameter directedInterval:   The directed interval by which to transpose the selected
    ///                                 pitches.
    /// - Parameter noteIDs:            The identities of the notes to transpose, or `nil` to
    ///                                 transpose every note in the table.
    ///
    /// - Throws:   ``NoteTable/Error/transposeFailure(_:_:_:_:)`` if a note cannot be transposed.
    public mutating func transpose(by directedInterval: DirectedInterval<IntervalType>,
                                   noteIDs: Set<NoteID>? = nil) throws(Error) {
        guard !notes.isEmpty,
              !directedInterval.interval.isUnison
        else { return }

        var newNotes = notes

        for (idx, note) in notes.enumerated() {
            guard noteIDs?.contains(note.noteID) ?? true
            else { continue }

            guard let newStartPitch = note.startPitch.transposed(by: directedInterval),
                  let newEndPitch = note.endPitch.transposed(by: directedInterval),
                  let newOrnamentation = Self._mapped(note.ornamentation, { $0.transposed(by: directedInterval) })
            else { throw Error.transposeFailure(note.attack, note.duration, note.startPitch, note.endPitch) }

            newNotes[idx] = StoredNote(noteID: note.noteID,
                                       attack: note.attack,
                                       duration: note.duration,
                                       startPitch: newStartPitch,
                                       endPitch: newEndPitch,
                                       extras: note.extras,
                                       ornamentation: Self.fittingPartner(newOrnamentation,
                                                                          startPitch: newStartPitch))
        }

        newNotes.sort()

        notes = newNotes

        pitchRange = Self.pitchRange(in: notes)
    }

    // MARK: Internal Instance Methods

    //
    // Exposed beyond this file (module-internal, not file-private) so `Part`'s wrapper can derive a
    // carried map's `entryIDs` from the same selected-notes range these methods resolve their own
    // anchor against, rather than recomputing it independently.
    //
    internal func selectedPitchRange(noteIDs: Set<NoteID>?) -> ClosedRange<PitchType>? {
        guard let noteIDs
        else { return pitchRange }

        return Self.pitchRange(in: notes.filter { noteIDs.contains($0.noteID) })
    }

    internal func selectedTimeRange(noteIDs: Set<NoteID>?) -> ClosedRange<TimeType>? {
        guard let noteIDs
        else { return timeRange }

        return Self.timeRange(in: notes.filter { noteIDs.contains($0.noteID) })
    }

    // MARK: Private Type Methods

    //
    // `ornamentation` with each grace and written partner pitch mapped by `transform`: `.some`
    // of the result (`.some(nil)` for none), or `nil` if a pitch can't be mapped, which fails
    // the whole note as its main pitches would.
    //
    private static func _mapped(_ ornamentation: Ornamentation?,
                                _ transform: (PitchType) -> PitchType?) -> Ornamentation?? {
        guard let ornamentation
        else { return .some(nil) }

        //
        // Not `try?`, which would flatten a failure into `.some(nil)` and silently drop the
        // ornamentation instead of failing the note.
        //
        do {
            let mapped = try ornamentation.mapPitches { pitch in
                guard let mapped = transform(pitch)
                else { throw ConversionFailure() }

                return mapped
            }

            return .some(mapped)
        } catch {
            return nil
        }
    }

    //
    // A slur runs the other way once its notes are reversed, so the note that ended it now
    // starts it. Each marker keeps its payload (the slur id, where the format has one), so a
    // note that ends one slur and starts another swaps both and the ids still pair up.
    //
    private static func _reversedExtras(_ extras: Extras?) -> Extras? {
        guard let extras
        else { return nil }

        var newExtras = extras
        let elements = extras.elements
        let oldSlurEnd = elements.first { $0.name == Extra.slurEnd.name }
        let oldSlurStart = elements.first { $0.name == Extra.slurStart.name }

        if let oldSlurEnd {
            newExtras.remove(oldSlurEnd)
        }

        if let oldSlurStart {
            newExtras.remove(oldSlurStart)
        }

        if let oldSlurEnd {
            newExtras.insert(Extra(name: Extra.slurStart.name,
                                   values: oldSlurEnd.values))
        }

        if let oldSlurStart {
            newExtras.insert(Extra(name: Extra.slurEnd.name,
                                   values: oldSlurStart.values))
        }

        return newExtras
    }

    //
    // `ornamentation` with its written lengths scaled by `factor`: `.some` of the result
    // (`.some(nil)` for none), or `nil` if a length can't be scaled, which fails the whole note
    // as its own duration would.
    //
    private static func _scaled(_ ornamentation: Ornamentation?,
                                by factor: Number) -> Ornamentation?? {
        guard let ornamentation
        else { return .some(nil) }

        return ornamentation.scaled(by: factor).map { .some($0) }
    }

    // MARK: Private Instance Methods

    //
    // A breath mark sits after its note, in the gap before whatever follows. Once the notes are
    // reversed, that gap is in front of the note instead, so the mark moves to the notes that now
    // come just before it — every reversed note at the latest attack earlier than its own (all of
    // a chord's notes, say) — and the breath stays between the same notes. Only reversed notes
    // count, since an unselected note was never on the other side of that gap; a note with no
    // reversed note before it keeps its mark.
    //
    private mutating func _moveBreathMarks(from sourceIDs: Set<NoteID>,
                                           noteIDs: Set<NoteID>?) {
        guard !sourceIDs.isEmpty
        else { return }

        let reversedNotes = notes.filter { noteIDs?.contains($0.noteID) ?? true }
        var markedIDs: Set<NoteID> = []

        for note in reversedNotes where sourceIDs.contains(note.noteID) {
            if let previousAttack = reversedNotes.lazy.map(\.attack).filter({ $0 < note.attack }).max() {
                for other in reversedNotes where other.attack == previousAttack {
                    markedIDs.insert(other.noteID)
                }
            } else {
                markedIDs.insert(note.noteID)
            }
        }

        for (idx, note) in notes.enumerated() {
            guard sourceIDs.contains(note.noteID) || markedIDs.contains(note.noteID)
            else { continue }

            let oldExtras = note.extras ?? Extras()
            let newExtras = markedIDs.contains(note.noteID)
                ? oldExtras.inserting(.breathMark)
                : oldExtras.removing(.breathMark)

            notes[idx] = StoredNote(noteID: note.noteID,
                                    attack: note.attack,
                                    duration: note.duration,
                                    startPitch: note.startPitch,
                                    endPitch: note.endPitch,
                                    extras: newExtras,
                                    ornamentation: note.ornamentation)
        }
    }

    //
    // `nil` resolves to `containing` (the selected notes' own range) — safe by construction, since
    // it's derived from the very notes being operated on. A caller-supplied anchor must be no later
    // than that range's low bound, or the stretch it pivots would be applied against notes it
    // doesn't actually bound.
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
    // notes/pitches being operated on. A caller-supplied range must fully contain `selectedRange`,
    // or the mirror it pivots around would reflect notes it doesn't actually bound.
    //
    private func _resolvedRange<BoundType: Comparable>(_ anchorRange: ClosedRange<BoundType>?,
                                                       containing selectedRange: ClosedRange<BoundType>) throws(Error) -> ClosedRange<BoundType> {
        guard let anchorRange
        else { return selectedRange }

        guard anchorRange.lowerBound <= selectedRange.lowerBound,
              anchorRange.upperBound >= selectedRange.upperBound
        else { throw Error.invalidAnchor }

        return anchorRange
    }
}

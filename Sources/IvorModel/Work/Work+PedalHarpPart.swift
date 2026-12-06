// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Public Instance Methods

    /// Works out a harp part’s pedal settings, replacing those it has: all of them, or those at
    /// and after a time.
    ///
    /// With the notes’ spelling fixed, the pedal moves themselves aren’t a choice: each letter’s
    /// pedal moves exactly when the position its notes need switches. What’s chosen is when each
    /// move falls — anywhere after the last note needing the old position, up to and including
    /// the first needing the new one — and which moves share a change. The choice weighs what
    /// ``harpPedalIssues(partID:rules:)`` reports: it never makes a combination of pedals no
    /// harpist can move at once when another way exists, keeps changes from coming too soon after
    /// the same foot’s last one or while a bass wire string of their letter rings, and prefers a
    /// change under the note it affects, then on a strong beat, then at a rest. Every note is
    /// covered except one that no setting can play (a double accidental, or a note that needs one
    /// letter in two positions) and one whose letter another note at the same time needs
    /// elsewhere; the checks report those, and any warnings left.
    ///
    /// Pedaling the whole part starts from the key in force at the work’s start (all naturals with
    /// no key): each letter starts where its first note needs it, since a harpist sets the pedals
    /// before playing. A part with no harp pedals becomes a harp part.
    /// Pedaling from a time keeps the entries before it and starts from the setting in force just
    /// before it; with no entry before it, the whole part is pedaled.
    ///
    /// Requirements come from the rendered work, at each written note’s attack: every pitch the
    /// note sounds, its ornaments’ included, needs its letter’s pedal from then. A grace note that
    /// sounds before the beat can stay uncovered.
    ///
    /// - Parameter partID: The ID of the harp part.
    /// - Parameter time:   The time to pedal from, in this work’s time basis, or `nil` to pedal the
    ///                     whole part. Defaults to `nil`.
    /// - Parameter rules:  The thresholds to weigh. Defaults to the default rules.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/pitchNotationMismatch(expected:)`` if it isn’t in standard pitch
    ///             notation; ``Work/Error/timeBasisMismatch(expected:)`` if `time` isn’t in its
    ///             time basis; ``Work/Error/unknownPartID(_:)`` if no part has the ID; otherwise,
    ///             a ``Work/Error`` if the work can’t be rendered.
    public mutating func pedalHarpPart(_ partID: PartID,
                                       from time: WorkTime? = nil,
                                       rules: HarpPedalRules = HarpPedalRules()) throws(Error) {
        try ensureUnlocked()

        switch content.cases {
        case let .standardBeat(parts, _, meterTable, keyTable):
            let from: BeatTime?

            switch time {
            case let .beat(beatTime):
                from = beatTime

            case .none:
                from = nil

            default:
                throw .timeBasisMismatch(expected: .beat)
            }

            try _pedalHarpPart(Self.harpPart(partID, in: parts),
                               from: from,
                               key: keyTable.key(at: .zero),
                               rules: rules,
                               beatStrength: { time in
                                   guard let position = meterTable.position(at: time),
                                         position.offset == .zero,
                                         position.beat != nil
                                   else { return 0 }

                                   return position.beat == 1 ? 2 : 1
                               },
                               seconds: { rendered in
                                   let converter = TimeConverter(tempoMap: rendered.tempoMap ?? TempoMap())

                                   return { converter.wallTime(at: $0).numberValue }
                               })

        case let .standardWall(parts, keyTable):
            let from: WallTime?

            switch time {
            case .none:
                from = nil

            case let .wall(wallTime):
                from = wallTime

            default:
                throw .timeBasisMismatch(expected: .wall)
            }

            try _pedalHarpPart(Self.harpPart(partID, in: parts),
                               from: from,
                               key: keyTable.key(at: .zero),
                               rules: rules,
                               beatStrength: { _ in 0 },
                               seconds: { _ in { $0.numberValue } })

        default:
            throw .pitchNotationMismatch(expected: .standard)
        }
    }

    // MARK: Private Type Methods

    //
    // Each foot's last change among `entries`, in seconds, with the letters it moved.
    //
    private static func _lastChanges(_ entries: [HarpPedalTable<some RenderableTime>.Entry],
                                     secondsAt: [Number: Number]) -> [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])] {
        var lastChanges: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])] = [:]

        for (previous, entry) in zip(entries, entries.dropFirst()) {
            let changes = entry.pedals.changes(from: previous.pedals)

            for foot in [HarpPedals.Foot.left, .right] {
                let letters = changes.letters(on: foot)

                if !letters.isEmpty,
                   let seconds = secondsAt[entry.time.number] {
                    lastChanges[foot] = (seconds, letters)
                }
            }
        }

        return lastChanges
    }

    // MARK: Private Instance Methods

    //
    // Pedals `part` (see `HarpPedaler`). Each candidate time's place in the rendered work comes
    // from a probe: the part, given an entry at every candidate (each unlike the one before, so
    // none folds), is rendered, and each entry, which keeps its ID, says where its time went —
    // after the lead-in and any fermata holds.
    //
    private mutating func _pedalHarpPart<TimeType: RenderableTime>(_ part: Part<TimeType, Pitch>,
                                                                   from requested: TimeType?,
                                                                   key: Key?,
                                                                   rules: HarpPedalRules,
                                                                   beatStrength: @escaping (TimeType) -> Int,
                                                                   seconds: (Work) -> (TimeType) -> Number) throws(Error) {
        let from = requested.flatMap { time in part.harpPedals.contains { $0.time < time } ? time : nil }
        let kept = part.harpPedals.filter { entry in from.map { entry.time < $0 } ?? false }
        var times: [Number: TimeType] = [:]
        var attackTimes: Set<Number> = []
        var writtenAttacks: [NoteID: TimeType] = [:]

        for strand in part.strands {
            for note in strand.noteTable {
                times[note.attack.number] = note.attack
                times[note.release.number] = note.release
                attackTimes.insert(note.attack.number)
                writtenAttacks[note.noteID] = note.attack
            }
        }

        for entry in kept {
            times[entry.time.number] = entry.time
        }

        var probe = HarpPedalTable<TimeType>()
        var probeIDs: [EntryID: TimeType] = [:]
        var alternate = HarpPedals.allNatural

        for (index, time) in times.values.sorted().enumerated() {
            alternate[letter: .d] = index.isMultiple(of: 2) ? .natural : .flat
            probeIDs[probe.insert(time: time, pedals: alternate).entryID] = time
        }

        var probed = self

        _ = try probed.modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { $0.harpPedals = probe }

        let traced = try probed.tracedRendering()

        guard let rendered = traced.rendering.work.part(part.partID, as: Part<TimeType, Pitch>.self),
              let notes = traced.tracedNotes(partID: part.partID, as: Part<TimeType, Pitch>.self)
        else { return }

        let clock = seconds(traced.rendering.work)
        var secondsAt: [Number: Number] = [:]

        for entry in rendered.harpPedals {
            if let time = probeIDs[entry.entryID] {
                secondsAt[time.number] = clock(entry.time)
            }
        }

        let candidates = times.values
            .filter { time in from.map { time >= $0 } ?? true }
            .sorted()
            .compactMap { time in secondsAt[time.number].map { (time: time, seconds: $0) } }
        let pedaler = HarpPedaler(notes: notes,
                                  writtenAttacks: writtenAttacks,
                                  noteSeconds: clock,
                                  candidates: candidates,
                                  attackTimes: attackTimes,
                                  start: kept.last?.pedals ?? HarpPedals(key: key ?? .atonal),
                                  from: from,
                                  previousChanges: Self._lastChanges(kept, secondsAt: secondsAt),
                                  beatStrength: beatStrength,
                                  muffles: RenderedHarpMuffles(rendered.harpMuffles, seconds: clock),
                                  rules: rules)
        var table = HarpPedalTable<TimeType>()

        for entry in kept {
            table.insert(time: entry.time,
                         pedals: entry.pedals,
                         extras: entry.extras)
        }

        for entry in pedaler.entries() {
            table.insert(time: entry.time,
                         pedals: entry.pedals)
        }

        _ = try modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { $0.harpPedals = table }
    }
}

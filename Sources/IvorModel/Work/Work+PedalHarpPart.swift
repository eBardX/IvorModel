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
    /// With the notes’ spelling fixed, as it is unless `allowingRespelling` is `true`, the pedal
    /// moves themselves aren’t a choice: each letter’s pedal moves exactly when the position its
    /// notes need switches. What’s chosen is when each move falls — anywhere after the last note
    /// needing the old position, up to and including the first needing the new one — and which
    /// moves share a change. The choice weighs what
    /// ``harpPedalIssues(partID:rules:)`` reports: it keeps changes from coming too soon after the
    /// same foot’s last one or while a string of their letter rings (a bass wire string above
    /// all), and prefers a change under the note it affects, then on a strong beat, then at a
    /// rest.
    ///
    /// It never moves two pedals at once with one foot, even two adjacent ones, which the checks
    /// only warn of: it splits them, whatever other warnings that brings, and where the notes leave
    /// no time to, it leaves a note uncovered instead. Every other note is covered except one that
    /// no setting can play (a double accidental, or a note that needs one letter in two positions)
    /// and one whose letter another note at the same time needs elsewhere. The checks report the
    /// uncovered notes, and any warnings left.
    ///
    /// Pedaling the whole part starts from the key in force at the work’s start (all naturals with
    /// no key): each letter starts where its first note needs it, since a harpist sets the pedals
    /// before playing. A part with no harp pedals becomes a harp part.
    /// Pedaling from a time keeps the entries before it and starts from the setting in force just
    /// before it; with no entry before it, the whole part is pedaled.
    ///
    /// Requirements come from the rendered work, from the earliest moment each written note
    /// sounds: every pitch the note sounds, its ornaments’ included, needs its letter’s pedal
    /// from the latest written attack or release at or before then (or from the start), so a
    /// grace note that sounds before the beat is covered by a change before it, when the note
    /// before it allows.
    ///
    /// With `addingMuffles`, a change that can’t avoid a string of its letter still ringing gets
    /// a muffle at its time damping those strings (see `HarpMuffle`), or as many of them as one
    /// hand can reach, the bass wire strings first; the checks still report the rest. Muffles
    /// already in the part are kept, and count as they do in the checks. Muffles change the sound,
    /// so they’re added only when asked for.
    ///
    /// With `allowingRespelling`, notes may also be spelled another way (E♯ for F, C♭ for B), which
    /// plays them on another string, where that covers a note, avoids a warning or saves a pedal
    /// move. Notes are respelled only as far as they help: all those, one after another, that keep a
    /// pedal in one position, or none. A respelled pitch names the same piano key, so in 12-TET the
    /// part sounds as it did, but not in every tuning. A note’s grace notes and written partner
    /// pitches can be respelled too; a note with an ornament whose partner isn’t written keeps its
    /// spelling, since that decides the partner. Times, durations, extras and note IDs are
    /// untouched.
    ///
    /// - Parameter partID:             The ID of the harp part.
    /// - Parameter time:               The time to pedal from, in this work’s time basis, or `nil`
    ///                                 to pedal the whole part. Defaults to `nil`.
    /// - Parameter rules:              The thresholds to weigh, or `nil` for the part’s own (see
    ///                                 ``harpPedalRules(partID:)``). Defaults to `nil`.
    /// - Parameter addingMuffles:      Whether to add muffles for the strings still ringing at a
    ///                                 change. Defaults to `false`.
    /// - Parameter allowingRespelling: Whether notes may be respelled, those from `time` on.
    ///                                 Defaults to `false`.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/pitchNotationMismatch(expected:)`` if it isn’t in standard pitch
    ///             notation; ``Work/Error/timeBasisMismatch(expected:)`` if `time` isn’t in its
    ///             time basis; ``Work/Error/unknownPartID(_:)`` if no part has the ID; otherwise,
    ///             a ``Work/Error`` if the work can’t be rendered.
    public mutating func pedalHarpPart(_ partID: PartID,
                                       from time: WorkTime? = nil,
                                       rules: HarpPedalRules? = nil,
                                       addingMuffles: Bool = false,
                                       allowingRespelling: Bool = false) throws(Error) {
        try ensureUnlocked()

        let rules = rules ?? harpPedalRules(partID: partID)

        switch content.cases {
        case let .standardScore(parts, _, meterTable, keyTable):
            let from: ScoreTime?

            switch time {
            case let .score(scoreTime):
                from = scoreTime

            case nil:
                from = nil

            default:
                throw .timeBasisMismatch(expected: .score)
            }

            try _pedalHarpPart(Self.harpPart(partID, in: parts),
                               from: from,
                               key: keyTable.key(at: .zero),
                               rules: rules,
                               addingMuffles: addingMuffles,
                               allowingRespelling: allowingRespelling,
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
            case let .wall(wallTime):
                from = wallTime

            case nil:
                from = nil

            default:
                throw .timeBasisMismatch(expected: .wall)
            }

            try _pedalHarpPart(Self.harpPart(partID, in: parts),
                               from: from,
                               key: keyTable.key(at: .zero),
                               rules: rules,
                               addingMuffles: addingMuffles,
                               allowingRespelling: allowingRespelling,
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
    // Adds a muffle at each entry of the part with `partID`, at or after `from`, where the checks
    // find strings still ringing: one muffle naming those one hand can reach, along with any the
    // part already muffles then, the wire strings first.
    //
    private mutating func _addRingingMuffles<TimeType: RenderableTime>(_ partID: PartID,
                                                                       from: TimeType?,
                                                                       rules: HarpPedalRules,
                                                                       as type: Part<TimeType, Pitch>.Type) throws(Error) {
        let issues = try harpPedalIssues(partID: partID,
                                         rules: rules)
        var ringing: [EntryID: Set<HarpString>] = [:]
        var ringingWire: Set<HarpString> = []

        for issue in issues {
            guard issue.kind == .wireStringRinging || issue.kind == .gutStringRinging,
                  let entryID = issue.entryID,
                  let string = issue.ringingString
            else { continue }

            ringing[entryID, default: []].insert(string)

            if issue.kind == .wireStringRinging {
                ringingWire.insert(string)
            }
        }

        guard !ringing.isEmpty
        else { return }

        _ = try modifyPart(partID, as: type) { part in
            for entry in part.harpPedals {
                guard let strings = ringing[entry.entryID],
                      from.map({ entry.time >= $0 }) ?? true
                else { continue }

                let reachable = HarpMuffle.reachableStrings(strings,
                                                            with: part.harpMuffles.namedStrings(at: entry.time),
                                                            preferring: ringingWire)

                if !reachable.isEmpty {
                    _ = part.harpMuffles.insert(time: entry.time,
                                                muffle: .strings(reachable))
                }
            }
        }
    }

    //
    // Pedals `part` (see `HarpPedaler`), with each candidate time's place in the rendered work
    // (see `harpPedalProbe(_:extraTimes:seconds:)`), then adds muffles for the strings still
    // ringing, with `addingMuffles`. With `allowingRespelling`, the notes are respelled first,
    // where that makes the pedaling easier (see `HarpPedaler.respelled(accepting:)`).
    //
    private mutating func _pedalHarpPart<TimeType: RenderableTime>(_ part: Part<TimeType, Pitch>,
                                                                   from requested: TimeType?,
                                                                   key: Key?,
                                                                   rules: HarpPedalRules,
                                                                   addingMuffles: Bool,
                                                                   allowingRespelling: Bool,
                                                                   beatStrength: @escaping (TimeType) -> Int,
                                                                   seconds: (Work) -> (TimeType) -> Number) throws(Error) {
        let from = requested.flatMap { time in part.harpPedals.contains { $0.time < time } ? time : nil }
        let kept = part.harpPedals.filter { entry in from.map { entry.time < $0 } ?? false }
        var attackTimes: Set<Number> = []
        var writtenAttacks: [NoteID: TimeType] = [:]

        for strand in part.strands {
            for note in strand.noteTable {
                attackTimes.insert(note.attack.number)
                writtenAttacks[note.noteID] = note.attack
            }
        }

        let probe = try harpPedalProbe(part,
                                       extraTimes: kept.map(\.time),
                                       seconds: seconds)

        guard let rendered = probe.traced.rendering.work.part(part.partID, as: Part<TimeType, Pitch>.self),
              let notes = probe.traced.tracedNotes(partID: part.partID, as: Part<TimeType, Pitch>.self)
        else { return }

        var secondsAt: [Number: Number] = [:]

        for candidate in probe.candidates {
            secondsAt[candidate.time.number] = candidate.seconds
        }

        let candidates = probe.candidates.filter { candidate in from.map { candidate.time >= $0 } ?? true }
        var pedaler = HarpPedaler(notes: notes,
                                  writtenAttacks: writtenAttacks,
                                  noteSeconds: probe.clock,
                                  candidates: candidates,
                                  attackTimes: attackTimes,
                                  start: kept.last?.pedals ?? HarpPedals(key: key ?? .atonal),
                                  from: from,
                                  previousChanges: Self._lastChanges(kept, secondsAt: secondsAt),
                                  beatStrength: beatStrength,
                                  muffles: RenderedHarpMuffles(rendered.harpMuffles, seconds: probe.clock),
                                  rules: rules)

        if allowingRespelling {
            let notes = Dictionary(uniqueKeysWithValues: part.strands.flatMap(\.noteTable.notes).map { ($0.noteID, $0) })

            pedaler = pedaler.respelled { notes[$0]?.accepts(spelling: $1) ?? false }
        }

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

        let spelling = pedaler.spelling

        _ = try modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { part in
            part.harpPedals = table

            for index in part.strands.indices where part.strands[index].noteTable.notes.contains(where: { spelling[$0.noteID] != nil }) {
                part.strands[index].noteTable = NoteTable(notes: part.strands[index].noteTable.notes.map { note in
                    spelling[note.noteID].map(note.respelled) ?? note
                })
            }
        }

        if addingMuffles {
            try _addRingingMuffles(part.partID,
                                   from: from,
                                   rules: rules,
                                   as: Part<TimeType, Pitch>.self)
        }
    }
}

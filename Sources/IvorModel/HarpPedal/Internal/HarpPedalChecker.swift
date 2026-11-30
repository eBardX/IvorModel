// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

//
// The harp pedal checks of one part (see `Work.harpPedalIssues(partID:rules:)`). They run on
// the rendered part, so they hear what sounds (ornament pitches, grace notes, fermata holds),
// and report at what's written: each rendered note is traced to its written note, and each
// rendered entry keeps its written entry's ID.
//
// One rule for one moment: a note attacking at an entry's time is played with that entry's
// setting, since a change belongs under the first note it affects.
//
internal struct HarpPedalChecker<TimeType: RenderableTime> {

    // MARK: Internal Initializers

    //
    // `written` is the part as written; `notes` and `table` are its rendered notes, traced, and
    // its rendered harp pedal table. `seconds` gives a rendered time in seconds; `workTime`
    // wraps a written time.
    //
    internal init(written: Part<TimeType, Pitch>,
                  notes: [Work.TracedNote<TimeType, Pitch>],
                  table: HarpPedalTable<TimeType>,
                  rules: HarpPedalRules,
                  seconds: (TimeType) -> Number,
                  workTime: @escaping (TimeType) -> WorkTime) {
        var writtenAttacks: [NoteID: TimeType] = [:]

        for strand in written.strands {
            for note in strand.noteTable {
                writtenAttacks[note.noteID] = note.attack
            }
        }

        var sourcePitches: [NoteID: [Pitch]] = [:]

        for traced in notes {
            sourcePitches[traced.sourceNoteID, default: []] += [traced.note.startPitch, traced.note.endPitch]
        }

        let sorted = notes.enumerated()
            .sorted { ($0.element.note.attack, $0.offset) < ($1.element.note.attack, $1.offset) }
            .map(\.element)

        self.changes = table.indices.dropFirst().compactMap { index in
            guard let changes = table.changes(at: index),
                  !changes.isEmpty
            else { return nil }

            return (table[index], changes)
        }
        self.coversLeadIn = written.harpPedals.first?.time.number == 0
        self.entrySeconds = Dictionary(table.map { ($0.entryID, seconds($0.time)) }) { first, _ in first }
        self.noteSeconds = sorted.map { seconds($0.note.attack) }
        self.notes = sorted
        self.rules = rules
        self.sourcePitches = sourcePitches
        self.table = table
        self.workTime = workTime
        self.writtenAttacks = writtenAttacks
        self.writtenEntryTimes = Dictionary(written.harpPedals.map { ($0.entryID, $0.time) }) { first, _ in first }
        self.writtenTable = written.harpPedals
    }

    // MARK: Private Type Aliases

    //
    // An issue with its written time, for sorting.
    //
    private typealias Found = (issue: Work.HarpPedalIssue, time: Number)

    // MARK: Private Instance Properties

    //
    // Each entry after the first that changes something, with what it changes.
    //
    private let changes: [(entry: HarpPedalTable<TimeType>.Entry, changes: HarpPedals.Changes)]

    //
    // Whether the first entry is at the work's start, so it also covers what sounds before it.
    //
    private let coversLeadIn: Bool

    private let entrySeconds: [EntryID: Number]

    //
    // The rendered notes in attack order.
    //
    private let notes: [Work.TracedNote<TimeType, Pitch>]

    private let noteSeconds: [Number]

    private let rules: HarpPedalRules

    //
    // Every pitch each written note sounds, start and end, its ornamentation's included.
    //
    private let sourcePitches: [NoteID: [Pitch]]

    private let table: HarpPedalTable<TimeType>
    private let workTime: (TimeType) -> WorkTime
    private let writtenAttacks: [NoteID: TimeType]
    private let writtenEntryTimes: [EntryID: TimeType]
    private let writtenTable: HarpPedalTable<TimeType>
}

// MARK: -

extension HarpPedalChecker {

    // MARK: Internal Instance Methods

    //
    // Every issue, in written time order; errors before warnings at one time, otherwise in the
    // order found.
    //
    internal func issues() -> [Work.HarpPedalIssue] {
        let found = _uncoveredNotes() + _combinations() + _changesTooSoon() + _wireStringsRinging()

        return found.enumerated()
            .sorted { lhs, rhs in
                let left = (lhs.element.time, lhs.element.issue.severity == .error ? 0 : 1, lhs.offset)
                let right = (rhs.element.time, rhs.element.issue.severity == .error ? 0 : 1, rhs.offset)

                return left < right
            }
            .map(\.element.issue)
    }

    // MARK: Private Type Methods

    private static func _isSameString(_ lhs: Pitch,
                                      _ rhs: Pitch) -> Bool {
        lhs.letter == rhs.letter && lhs.octave == rhs.octave
    }

    //
    // Whether `pitch` is on a bass wire string: its letter and octave, as spelled, at or below
    // `top`'s.
    //
    private static func _isWireString(_ pitch: Pitch,
                                      top: Pitch) -> Bool {
        (pitch.octave.intValue, pitch.letter.order) <= (top.octave.intValue, top.letter.order)
    }

    // MARK: Private Instance Methods

    //
    // A change by a foot too soon after that foot's previous change. An entry is reported once,
    // however many of its feet are too soon.
    //
    private func _changesTooSoon() -> [Found] {
        var previous: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])] = [:]
        var found: [Found] = []

        for (entry, changes) in changes {
            let seconds = entrySeconds[entry.entryID] ?? 0
            var isTooSoon = false

            for foot in [HarpPedals.Foot.left, .right] {
                let letters = changes.letters(on: foot)

                guard !letters.isEmpty
                else { continue }

                if let last = previous[foot] {
                    let isSamePedal = letters.count == 1 && letters == last.letters
                    let limit = (isSamePedal ? rules.samePedalTime : rules.changeTime).duration.numberValue

                    if seconds - last.seconds < limit {
                        isTooSoon = true
                    }
                }

                previous[foot] = (seconds, letters)
            }

            if isTooSoon {
                found.append(_entryIssue(.changeTooSoon, entry))
            }
        }

        return found
    }

    //
    // Pedals one entry can't change at once, or can only with difficulty.
    //
    private func _combinations() -> [Found] {
        var found: [Found] = []

        for (entry, changes) in changes {
            if changes.count >= 3 {
                found.append(_entryIssue(.tooManyPedals, entry))
                continue
            }

            for foot in [HarpPedals.Foot.left, .right] {
                let letters = changes.letters(on: foot)

                guard letters.count == 2
                else { continue }

                found.append(_entryIssue(HarpPedals.Foot.areAdjacent(letters[0], letters[1]) ? .adjacentPedalsOnOneFoot : .nonAdjacentPedalsOnOneFoot,
                                         entry))
            }
        }

        return found
    }

    //
    // The entry in force at a rendered attack: the last at or before it, or the first entry
    // for what sounds before it when that entry is at the work's start.
    //
    private func _entry(at attack: TimeType) -> HarpPedalTable<TimeType>.Entry? {
        if let index = table.governingIndex(at: attack) {
            return table[table.index(table.startIndex, offsetBy: index)]
        }

        return coversLeadIn ? table.first : nil
    }

    private func _entryIssue(_ kind: Work.HarpPedalIssue.Kind,
                             _ entry: HarpPedalTable<TimeType>.Entry,
                             note: Work.TracedNote<TimeType, Pitch>? = nil) -> Found {
        let time = writtenEntryTimes[entry.entryID] ?? entry.time

        return (Work.HarpPedalIssue(kind: kind,
                                    time: workTime(time),
                                    entryID: entry.entryID,
                                    noteID: note?.sourceNoteID,
                                    strandID: note?.strandID),
                time.number)
    }

    //
    // The changes that make the setting in force at a written note's attack (all naturals before
    // the first entry) cover every pitch it sounds, or `nil` if no setting can or none are needed.
    //
    private func _fix(for noteID: NoteID,
                      at attack: TimeType) -> HarpPedals.Changes? {
        var positions: [Pitch.Letter: HarpPedals.Position] = [:]

        for pitch in sourcePitches[noteID] ?? [] {
            guard let position = HarpPedals.Position(pitch.accidental),
                  positions[pitch.letter].map({ $0 == position }) ?? true
            else { return nil }

            positions[pitch.letter] = position
        }

        let base = writtenTable[attack] ?? .allNatural
        let fix = base.applying(HarpPedals.Changes(positions)).changes(from: base)

        return fix.isEmpty ? nil : fix
    }

    //
    // Each written note with a rendered note whose start or end pitch the setting in force at
    // its attack doesn't cover, reported once, at its first failure.
    //
    private func _uncoveredNotes() -> [Found] {
        var found: [Found] = []
        var reported: Set<NoteID> = []

        for traced in notes where !reported.contains(traced.sourceNoteID) {
            let entry = _entry(at: traced.note.attack)

            if let pedals = entry?.pedals,
               pedals.covers(traced.note.startPitch),
               pedals.covers(traced.note.endPitch) {
                continue
            }

            let time = writtenAttacks[traced.sourceNoteID] ?? traced.note.attack

            reported.insert(traced.sourceNoteID)
            found.append((Work.HarpPedalIssue(kind: .uncoveredNote,
                                              time: workTime(time),
                                              entryID: entry?.entryID,
                                              noteID: traced.sourceNoteID,
                                              strandID: traced.strandID,
                                              fix: _fix(for: traced.sourceNoteID,
                                                        at: time)),
                          time.number))
        }

        return found
    }

    //
    // For each pedal an entry moves, the last note of its letter on a wire string before the
    // entry, if it rings under `wireRingTime` before it, and the first notes at or after the
    // entry don't replay that string.
    //
    private func _wireStringsRinging() -> [Found] {
        var found: [Found] = []

        for (entry, changes) in changes {
            let seconds = entrySeconds[entry.entryID] ?? 0
            let after = notes.partitioningIndex { $0.note.attack >= entry.time }
            let replayed = after < notes.endIndex ? notes[after...].prefix { $0.note.attack == notes[after].note.attack } : []

            for letter in changes.letters {
                guard let last = notes[..<after].lastIndex(where: { $0.note.startPitch.letter == letter
                                                                       && Self._isWireString($0.note.startPitch, top: rules.wireStringTop)
                }),
                      seconds - noteSeconds[last] < rules.wireRingTime.duration.numberValue,
                      !replayed.contains(where: { Self._isSameString($0.note.startPitch, notes[last].note.startPitch) })
                else { continue }

                found.append(_entryIssue(.wireStringRinging, entry, note: notes[last]))
            }
        }

        return found
    }
}

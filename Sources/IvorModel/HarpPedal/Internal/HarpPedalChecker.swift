// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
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
// An uncovered note's fix belongs where the note first sounds, which for a grace note before the
// beat or a rolled chord is before its written attack: at the latest candidate (a written attack
// or release, or an entry's time) at or before then, from `candidates`, which are asked for only
// when some note is uncovered, since finding them renders the work again.
//
internal struct HarpPedalChecker<TimeType: RenderableTime> {

    // MARK: Internal Initializers

    //
    // `written` is the part as written; `notes`, `table` and `muffles` are its rendered notes,
    // traced, and its rendered harp pedal and muffle tables. `seconds` gives a rendered time in
    // seconds; `workTime` wraps a written time. `candidates` gives the written times a fix may
    // fall at, each with its rendered time in seconds, in time order.
    //
    internal init(written: Part<TimeType, Pitch>,
                  notes: [Work.TracedNote<TimeType, Pitch>],
                  table: HarpPedalTable<TimeType>,
                  muffles: HarpMuffleTable<TimeType>,
                  rules: HarpPedalRules,
                  seconds: (TimeType) -> Number,
                  workTime: @escaping (TimeType) -> WorkTime,
                  candidates: @escaping () -> [(time: TimeType, seconds: Number)]) {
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

        var sourceIndices: [NoteID: [Int]] = [:]

        for (index, traced) in sorted.enumerated() {
            sourceIndices[traced.sourceNoteID, default: []].append(index)
        }

        self.candidates = candidates
        self.changes = table.indices.dropFirst().compactMap { index in
            guard let changes = table.changes(at: index),
                  !changes.isEmpty
            else { return nil }

            return (table[index], changes)
        }
        self.coversLeadIn = written.harpPedals.first?.time.number == 0
        self.entrySeconds = Dictionary(table.map { ($0.entryID, seconds($0.time)) }) { first, _ in first }
        self.muffles = RenderedHarpMuffles(muffles, seconds: seconds)
        self.noteSeconds = sorted.map { seconds($0.note.attack) }
        self.notes = sorted
        self.rules = rules
        self.sourceIndices = sourceIndices
        self.sourcePitches = sourcePitches
        self.table = table
        self.workTime = workTime
        self.writtenAttacks = writtenAttacks
        self.writtenEntryTimes = Dictionary(written.harpPedals.map { ($0.entryID, $0.time) }) { first, _ in first }
        self.writtenMuffles = written.harpMuffles
        self.writtenTable = written.harpPedals
    }

    // MARK: Private Type Aliases

    //
    // An issue with its written time, for sorting.
    //
    private typealias Found = (issue: Work.HarpPedalIssue, time: Number)

    // MARK: Private Instance Properties

    private let candidates: () -> [(time: TimeType, seconds: Number)]

    //
    // Each entry after the first that changes something, with what it changes.
    //
    private let changes: [(entry: HarpPedalTable<TimeType>.Entry, changes: HarpPedals.Changes)]

    //
    // Whether the first entry is at the work's start, so it also covers what sounds before it.
    //
    private let coversLeadIn: Bool

    private let entrySeconds: [EntryID: Number]
    private let muffles: RenderedHarpMuffles

    //
    // The rendered notes in attack order.
    //
    private let notes: [Work.TracedNote<TimeType, Pitch>]

    private let noteSeconds: [Number]

    private let rules: HarpPedalRules

    //
    // Each written note's rendered notes, by index into `notes`, in attack order.
    //
    private let sourceIndices: [NoteID: [Int]]

    //
    // Every pitch each written note sounds, start and end, its ornamentation's included.
    //
    private let sourcePitches: [NoteID: [Pitch]]

    private let table: HarpPedalTable<TimeType>
    private let workTime: (TimeType) -> WorkTime
    private let writtenAttacks: [NoteID: TimeType]
    private let writtenEntryTimes: [EntryID: TimeType]
    private let writtenMuffles: HarpMuffleTable<TimeType>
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
        let found = _uncoveredNotes() + _combinations() + _changesTooSoon() + _wireStringsRinging() + _gutStringsRinging() + _unplayableMuffles()

        return found.enumerated()
            .sorted { lhs, rhs in
                let left = (lhs.element.time, lhs.element.issue.severity == .error ? 0 : 1, lhs.offset)
                let right = (rhs.element.time, rhs.element.issue.severity == .error ? 0 : 1, rhs.offset)

                return left < right
            }
            .map(\.element.issue)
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
            var tightest: (elapsed: Number, limit: Number)?

            for foot in [HarpPedals.Foot.left, .right] {
                let letters = changes.letters(on: foot)

                guard !letters.isEmpty
                else { continue }

                if let last = previous[foot] {
                    let isSamePedal = letters.count == 1 && letters == last.letters
                    let limit = (isSamePedal ? rules.samePedalTime : rules.changeTime).duration.numberValue

                    let elapsed = seconds - last.seconds

                    //
                    // When both feet are too soon, the one furthest short of its time.
                    //
                    if elapsed < limit,
                       tightest.map({ elapsed / limit < $0.elapsed / $0.limit }) ?? true {
                        tightest = (elapsed, limit)
                    }
                }

                previous[foot] = (seconds, letters)
            }

            if let tightest {
                let timing = WallDuration(numberValue: tightest.elapsed).flatMap { elapsed in
                    WallDuration(numberValue: tightest.limit).map { Work.HarpPedalIssue.Timing(elapsed: elapsed, recommended: $0) }
                }

                found.append(_entryIssue(.changeTooSoon, entry, timing: timing))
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
                             note: Work.TracedNote<TimeType, Pitch>? = nil,
                             timing: Work.HarpPedalIssue.Timing? = nil,
                             ringingString: HarpString? = nil) -> Found {
        let time = writtenEntryTimes[entry.entryID] ?? entry.time

        return (Work.HarpPedalIssue(kind: kind,
                                    time: workTime(time),
                                    entryID: entry.entryID,
                                    noteID: note?.sourceNoteID,
                                    strandID: note?.strandID,
                                    timing: timing,
                                    ringingString: ringingString),
                time.number)
    }

    //
    // The changes to the setting in force at `time` (all naturals before the first entry) that
    // give a written note's letters these `positions`, if they're a fix there: `nil` if none are
    // needed, if another note sounding from then (`seconds`, `nil` for always) until the note
    // first sounds (`earliest`) needs a pedal they move where it was, if they would have one foot
    // move two pedals at once (see `_pairsPedals(_:at:)`), or if the note still has a
    // rendered note uncovered: one before then, by the entry already in force, or one after, by
    // an entry after `time`.
    //
    private func _fix(_ positions: [Pitch.Letter: HarpPedals.Position],
                      for noteID: NoteID,
                      at time: TimeType,
                      seconds start: Number?,
                      earliest: Number) -> HarpPedals.Changes? {
        let base = writtenTable[time] ?? .allNatural
        let fix = base.applying(HarpPedals.Changes(positions)).changes(from: base)

        guard !fix.isEmpty,
              !_pairsPedals(fix, at: time)
        else { return nil }

        for (index, traced) in notes.enumerated() where traced.sourceNoteID != noteID {
            let seconds = noteSeconds[index]

            guard start.map({ seconds >= $0 }) ?? true
            else { continue }

            guard seconds <= earliest
            else { break }

            for pitch in [traced.note.startPitch, traced.note.endPitch] {
                if let position = fix[letter: pitch.letter],
                   let other = HarpPedals.Position(pitch.accidental),
                   other != position {
                    return nil
                }
            }
        }

        for index in sourceIndices[noteID] ?? [] {
            let traced = notes[index]
            let seconds = noteSeconds[index]
            let governing: HarpPedalTable<TimeType>.Entry?

            if let start, seconds < start {
                governing = _entry(at: traced.note.attack)

                guard governing != nil
                else { return nil }
            } else {
                governing = table.last { entry in
                    (writtenEntryTimes[entry.entryID] ?? entry.time) > time
                        && (entrySeconds[entry.entryID] ?? 0) <= seconds
                }
            }

            if let governing,
               !governing.pedals.covers(traced.note.startPitch) || !governing.pedals.covers(traced.note.endPitch) {
                return nil
            }
        }

        return fix
    }

    //
    // The changes that cover every pitch a written note sounds, and the written time they belong
    // at: the latest of `candidates` at or before the earliest time the note sounds and its
    // written attack, or the work's start when none is (the first entry there covers a lead-in);
    // failing that, its written attack, as when the note's early sounds are already covered and
    // an entry at its attack would undo a change before them. `nil` if neither works.
    //
    private func _fix(for noteID: NoteID,
                      at attack: TimeType,
                      candidates: [(time: TimeType, seconds: Number)]) -> (changes: HarpPedals.Changes, time: TimeType)? {
        var positions: [Pitch.Letter: HarpPedals.Position] = [:]

        for pitch in sourcePitches[noteID] ?? [] {
            guard let position = HarpPedals.Position(pitch.accidental),
                  positions[pitch.letter].map({ $0 == position }) ?? true
            else { return nil }

            positions[pitch.letter] = position
        }

        let indices = sourceIndices[noteID] ?? []

        guard let earliest = indices.first.map({ noteSeconds[$0] })
        else { return nil }

        let attackSeconds = candidates.first { $0.time == attack }?.seconds
        var tries: [(time: TimeType, seconds: Number?)] = [(attack, attackSeconds)]

        //
        // At the work's start, the first entry also covers what sounds before it: no bound.
        //
        if let early = HarpPedalCandidates.latest(in: candidates, atOrBefore: earliest, attack: attack) {
            if early != attack {
                tries.insert((early, candidates.first { $0.time == early }?.seconds), at: 0)
            }
        } else if attack != .zero {
            tries.insert((.zero, nil), at: 0)
        } else {
            tries = [(attack, nil)]
        }

        for (time, seconds) in tries {
            if let changes = _fix(positions,
                                  for: noteID,
                                  at: time,
                                  seconds: seconds,
                                  earliest: earliest) {
                return (changes, time)
            }
        }

        return nil
    }

    //
    // For each pedal an entry moves, each gut or nylon string of its letter whose last note before
    // the entry is under its ring time before it, unless the first notes at or after the entry
    // replay that string or a muffle damps it in between; from the lowest string up.
    //
    private func _gutStringsRinging() -> [Found] {
        var found: [Found] = []
        let longest = max(rules.midLowRingTime.duration.numberValue,
                          rules.midRingTime.duration.numberValue,
                          rules.highRingTime.duration.numberValue)

        for (entry, changes) in changes {
            let seconds = entrySeconds[entry.entryID] ?? 0
            let after = notes.partitioningIndex { $0.note.attack >= entry.time }
            let replayed = after < notes.endIndex ? notes[after...].prefix { $0.note.attack == notes[after].note.attack } : []

            for letter in changes.letters {
                var ringing: [(string: HarpString, index: Int)] = []
                var seen: Set<HarpString> = []

                //
                // From the latest note back, so each string's last attack comes first, until the
                // notes are too old for any of these strings to ring.
                //
                for index in notes[..<after].indices.reversed() {
                    let elapsed = seconds - noteSeconds[index]

                    guard elapsed < longest
                    else { break }

                    let pitch = notes[index].note.startPitch
                    let string = HarpString(pitch)

                    guard pitch.letter == letter,
                          rules.register(of: string) != .wire,
                          seen.insert(string).inserted,
                          elapsed < rules.ringTime(of: string).duration.numberValue,
                          !replayed.contains(where: { HarpString($0.note.startPitch) == string }),
                          !muffles.damps(string, after: noteSeconds[index], through: seconds, wireStringTop: rules.wireStringTop)
                    else { continue }

                    ringing.append((string, index))
                }

                for (string, index) in ringing.sorted(by: { $0.string < $1.string }) {
                    let timing = WallDuration(numberValue: seconds - noteSeconds[index]).map { elapsed in
                        Work.HarpPedalIssue.Timing(elapsed: elapsed, recommended: rules.ringTime(of: string).duration)
                    }

                    found.append(_entryIssue(.gutStringRinging, entry, note: notes[index], timing: timing, ringingString: string))
                }
            }
        }

        return found
    }

    //
    // Whether `fix`, made at `time`, would have a foot move one of its pedals together with
    // another, adjacent or not, or move one of them as the third pedal at once: at `time`, or at
    // the next entry, which keeps its setting and so may have to move them back. The checks only
    // warn of two adjacent pedals, but that's for a player to choose, never for a fix to suggest.
    // The first entry is no change: a harpist sets the pedals before playing.
    //
    private func _pairsPedals(_ fix: HarpPedals.Changes,
                              at time: TimeType) -> Bool {
        let setting = (writtenTable[time] ?? .allNatural).applying(fix)
        let before = writtenTable.last { $0.time < time }.map { setting.changes(from: $0.pedals) }
        let after = writtenTable.first { $0.time > time }.map { $0.pedals.changes(from: setting) }

        return [before, after].compactMap(\.self).contains { changes in
            let isInvolved = changes.letters.contains { fix[letter: $0] != nil }

            return isInvolved && changes.count > 2
                || [HarpPedals.Foot.left, .right].contains { foot in
                    let letters = changes.letters(on: foot)

                    return letters.count > 1 && letters.contains { fix[letter: $0] != nil }
                }
        }
    }

    //
    // The other spelling of an uncovered note that the settings already in force play, if it sounds
    // one pitch only and no note it attacks with has that string.
    //
    private func _respelling(for noteID: NoteID) -> Pitch? {
        let indices = sourceIndices[noteID] ?? []

        guard let pitch = sourcePitches[noteID]?.first,
              sourcePitches[noteID]?.allSatisfy({ $0 == pitch }) ?? false
        else { return nil }

        return pitch.otherPedalSpellings.first { respelled in
            indices.allSatisfy { index in
                let attack = notes[index].note.attack
                let first = notes.partitioningIndex { $0.note.attack >= attack }
                let chord = notes[first...].prefix { $0.note.attack == attack }

                return _entry(at: attack)?.pedals.covers(respelled) ?? false
                    && !chord.contains { HarpString($0.note.startPitch) == HarpString(respelled) }
            }
        }
    }

    //
    // Each written note with a rendered note whose start or end pitch the setting in force at
    // its attack doesn't cover, reported once, at its first failure.
    //
    private func _uncoveredNotes() -> [Found] {
        var found: [Found] = []
        var reported: Set<NoteID> = []
        var fixCandidates: [(time: TimeType, seconds: Number)]?

        for traced in notes where !reported.contains(traced.sourceNoteID) {
            let entry = _entry(at: traced.note.attack)

            if let pedals = entry?.pedals,
               pedals.covers(traced.note.startPitch),
               pedals.covers(traced.note.endPitch) {
                continue
            }

            let time = writtenAttacks[traced.sourceNoteID] ?? traced.note.attack
            let candidates = fixCandidates ?? self.candidates()
            let fix = _fix(for: traced.sourceNoteID,
                           at: time,
                           candidates: candidates)

            fixCandidates = candidates
            reported.insert(traced.sourceNoteID)
            found.append((Work.HarpPedalIssue(kind: .uncoveredNote,
                                              time: workTime(time),
                                              entryID: entry?.entryID,
                                              noteID: traced.sourceNoteID,
                                              strandID: traced.strandID,
                                              fix: fix?.changes,
                                              fixTime: fix.map { workTime($0.time) },
                                              respelling: _respelling(for: traced.sourceNoteID)),
                          time.number))
        }

        return found
    }

    //
    // Each muffle naming strings one hand can't damp at once: by themselves, or with those named
    // before it at the same time.
    //
    private func _unplayableMuffles() -> [Found] {
        var held: (time: TimeType, strings: Set<HarpString>)?
        var found: [Found] = []

        for entry in writtenMuffles {
            guard case let .strings(strings) = entry.muffle
            else { continue }

            let together = held?.time == entry.time ? strings.union(held?.strings ?? []) : strings

            held = (entry.time, together)

            if !HarpMuffle.strings(together).isPlayable {
                found.append((Work.HarpPedalIssue(kind: .unplayableMuffle,
                                                  time: workTime(entry.time),
                                                  entryID: entry.entryID),
                              entry.time.number))
            }
        }

        return found
    }

    //
    // For each pedal an entry moves, the last note of its letter on a wire string before the
    // entry, if it rings under `wireRingTime` before it, the first notes at or after the entry
    // don't replay that string, and no muffle damps it in between.
    //
    private func _wireStringsRinging() -> [Found] {
        var found: [Found] = []
        let wireTop = HarpString(rules.wireStringTop)

        for (entry, changes) in changes {
            let seconds = entrySeconds[entry.entryID] ?? 0
            let after = notes.partitioningIndex { $0.note.attack >= entry.time }
            let replayed = after < notes.endIndex ? notes[after...].prefix { $0.note.attack == notes[after].note.attack } : []

            for letter in changes.letters {
                guard let last = notes[..<after].lastIndex(where: { $0.note.startPitch.letter == letter
                                                                       && HarpString($0.note.startPitch) <= wireTop
                }),
                      seconds - noteSeconds[last] < rules.wireRingTime.duration.numberValue
                else { continue }

                let string = HarpString(notes[last].note.startPitch)

                guard !replayed.contains(where: { HarpString($0.note.startPitch) == string }),
                      !muffles.damps(string, after: noteSeconds[last], through: seconds, wireStringTop: rules.wireStringTop)
                else { continue }

                let elapsed = seconds - noteSeconds[last]
                let timing = WallDuration(numberValue: elapsed).map { elapsed in
                    Work.HarpPedalIssue.Timing(elapsed: elapsed, recommended: rules.wireRingTime.duration)
                }

                found.append(_entryIssue(.wireStringRinging, entry, note: notes[last], timing: timing, ringingString: string))
            }
        }

        return found
    }
}

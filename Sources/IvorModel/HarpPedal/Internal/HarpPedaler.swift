// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

//
// Works out a harp part's pedal settings (see `Work.pedalHarpPart(_:from:rules:addingMuffles:)`).
//
// With the spelling fixed, which pedal moves happen isn't a choice: each letter moves exactly
// when the position its notes need switches. What's chosen is when each move falls, within its
// window (after the last note needing the old position, up to and including the first needing
// the new one), and so which moves share an entry. The choice is
// made per foot, since every combination rule and every timing rule is about one foot: a
// dynamic program over each foot's moves, in window order, choosing among candidate times (the
// written attacks and releases of the part's notes), with the checks' findings as costs. So the
// result covers every note that can be covered, never makes an impossible combination when a
// schedule without one exists, and keeps the timing warnings few.
//
// Requirements are read from the rendered notes, traced to their written notes, at the earliest
// time each written note sounds: every pitch it sounds needs its letter's pedal from then on. A
// requirement is placed at the latest candidate at or before then (and at or before the note's
// written attack), so a grace note before the beat is covered by a change before it; with no
// such candidate, at the start, whose setting covers a lead-in. A note whose own
// pitches can't all be covered (a double accidental, or one letter in two positions), or whose
// letter another note at the same time needs elsewhere, is left uncovered; the checks report it.
//
internal struct HarpPedaler<TimeType: RenderableTime> {

    // MARK: Internal Initializers

    //
    // `notes` are the part's rendered notes, traced, and `noteSeconds` gives a rendered time in
    // seconds. `candidates` are the written times a change may fall at, each with its rendered
    // time in seconds, in time order. `start` is the setting in force when pedaling starts:
    // the key's at the part's start (`from` is `nil`), when each letter starts where its first
    // note needs it at no cost; or the setting just before `from`, when every move is paid for.
    // `previousChanges` are each foot's last change before `from`, in seconds, with its letters.
    // `beatStrength` scores a written time: 2 on a downbeat, 1 on another beat, 0 otherwise.
    // `muffles` are the part's muffles, which clear a wire string as the checks let them.
    //
    internal init(notes: [Work.TracedNote<TimeType, Pitch>],
                  writtenAttacks: [NoteID: TimeType],
                  noteSeconds: (TimeType) -> Number,
                  candidates: [(time: TimeType, seconds: Number)],
                  attackTimes: Set<Number>,
                  start: HarpPedals,
                  from: TimeType?,
                  previousChanges: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])],
                  beatStrength: @escaping (TimeType) -> Int,
                  muffles: RenderedHarpMuffles,
                  rules: HarpPedalRules) {
        let sorted = notes.enumerated()
            .sorted { ($0.element.note.attack, $0.offset) < ($1.element.note.attack, $1.offset) }
            .map(\.element)

        self.attackTimes = attackTimes
        self.beatStrength = beatStrength
        self.candidates = candidates
        self.from = from
        self.muffles = muffles
        let seconds = sorted.map { noteSeconds($0.note.attack) }
        var earliestSeconds: [NoteID: Number] = [:]

        for (traced, seconds) in zip(sorted, seconds) where earliestSeconds[traced.sourceNoteID] == nil {
            earliestSeconds[traced.sourceNoteID] = seconds
        }

        self.earliestSeconds = earliestSeconds
        self.noteSeconds = seconds
        self.notes = sorted
        self.previousChanges = previousChanges
        self.rules = rules
        self.start = start
        self.writtenAttacks = writtenAttacks
    }

    // MARK: Private Instance Properties

    private let attackTimes: Set<Number>
    private let beatStrength: (TimeType) -> Int
    private let candidates: [(time: TimeType, seconds: Number)]

    //
    // The earliest time each written note sounds, in seconds.
    //
    private let earliestSeconds: [NoteID: Number]

    private let from: TimeType?
    private let muffles: RenderedHarpMuffles

    //
    // The rendered notes in attack order, with their attacks in seconds.
    //
    private let notes: [Work.TracedNote<TimeType, Pitch>]

    private let noteSeconds: [Number]
    private let previousChanges: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])]
    private let rules: HarpPedalRules
    private let start: HarpPedals
    private let writtenAttacks: [NoteID: TimeType]
}

// MARK: -

extension HarpPedaler {

    // MARK: Internal Instance Methods

    //
    // The pedal settings from the start on: the starting setting at the start (time zero, or
    // `from`), then an entry wherever moves fall.
    //
    internal func entries() -> [(time: TimeType, pedals: HarpPedals)] {
        let (setting, moves) = _moves()
        var placed: [(index: Int, move: Move)] = []

        for foot in [HarpPedals.Foot.left, .right] {
            let footMoves = moves.filter { HarpPedals.Foot.foot(for: $0.letter) == foot }
                .sorted { ($0.upper, $0.lower) < ($1.upper, $1.lower) }

            placed += zip(_schedule(footMoves, foot: foot), footMoves).map { ($0, $1) }
        }

        var pedals = setting
        var entries = [(time: from ?? .zero, pedals: setting)]

        for (index, group) in Dictionary(grouping: placed, by: \.index).sorted(by: { $0.key < $1.key }) {
            for (_, move) in group {
                pedals[letter: move.letter] = move.position
            }

            if let last = entries.last,
               last.time == candidates[index].time {
                entries[entries.count - 1].pedals = pedals
            } else {
                entries.append((candidates[index].time, pedals))
            }
        }

        return entries
    }

    // MARK: Private Type Properties

    //
    // The costs a schedule weighs: an impossible combination far above any warning; an adjacent
    // pair above the other warnings, since it risks wrong notes (hard, unreliable, impossible for
    // small feet) where a tight change only asks the player to hurry; a ringing gut or nylon string
    // below the other warnings, since a muffle after its note clears it; and a placement away
    // from the affected note well below all of them.
    //
    private static var adjacentPairCost: Int {
        150
    }

    private static var gutRingCost: Int {
        50
    }

    private static var impossibleCost: Int {
        10_000
    }

    private static var notAtAffectedNoteCost: Int {
        10
    }

    private static var warningCost: Int {
        100
    }

    // MARK: Private Instance Methods

    //
    // The candidates (by index) in a move's window.
    //
    private func _candidates(_ move: Move) -> [Int] {
        candidates.indices.filter { index in
            let time = candidates[index].time

            return (move.isLowerInclusive ? time >= move.lower : time > move.lower) && time <= move.upper
        }
    }

    //
    // Whether moving `letter`'s pedal at `seconds` would bend a gut or nylon string of that letter
    // still ringing, as the checks judge it: its last attack before then is under `gutRingTime`
    // earlier, the first notes at or after then don't replay it, and no muffle damps it between.
    //
    private func _gutRings(_ letter: Pitch.Letter,
                           at seconds: Number) -> Bool {
        let after = noteSeconds.partitioningIndex { $0 >= seconds }
        let wireTop = HarpString(rules.wireStringTop)
        let limit = rules.gutRingTime.duration.numberValue
        let replayed = after < notes.endIndex ? notes[after...].prefix { $0.note.attack == notes[after].note.attack } : []
        var seen: Set<HarpString> = []

        for index in notes[..<after].indices.reversed() {
            guard seconds - noteSeconds[index] < limit
            else { break }

            let pitch = notes[index].note.startPitch
            let string = HarpString(pitch)

            guard pitch.letter == letter,
                  string > wireTop,
                  seen.insert(string).inserted
            else { continue }

            if !replayed.contains(where: { HarpString($0.note.startPitch) == string }),
               !muffles.damps(string, after: noteSeconds[index], through: seconds, wireStringTop: rules.wireStringTop) {
                return true
            }
        }

        return false
    }

    //
    // The starting setting and the moves after it.
    //
    private func _moves() -> (HarpPedals, [Move]) {
        var requirements: [Pitch.Letter: [(time: TimeType, position: HarpPedals.Position)]] = [:]

        for (noteID, positions) in _requirements() {
            guard let time = _requirementTime(noteID)
            else { continue }

            for (letter, position) in positions {
                requirements[letter, default: []].append((time, position))
            }
        }

        var setting = start
        var moves: [Move] = []

        for letter in HarpPedals.letters {
            guard let list = requirements[letter]?.sorted(by: { $0.time < $1.time }),
                  let first = list.first
            else { continue }

            var current = setting[letter: letter]
            var lastTime = from ?? first.time
            var isLowerInclusive = from != nil

            if from == nil {
                setting[letter: letter] = first.position
                current = first.position
            }

            for requirement in list {
                if requirement.position == current {
                    lastTime = requirement.time
                    isLowerInclusive = false
                    continue
                }

                //
                // Two notes at one time need this letter in two positions.
                //
                guard isLowerInclusive || requirement.time > lastTime
                else { continue }

                moves.append(Move(isLowerInclusive: isLowerInclusive,
                                  letter: letter,
                                  lower: lastTime,
                                  position: requirement.position,
                                  upper: requirement.time))
                current = requirement.position
                lastTime = requirement.time
                isLowerInclusive = false
            }
        }

        return (setting, moves)
    }

    //
    // The cost of two moves on one foot, the second at or after the first.
    //
    private func _pairCost(_ first: (letter: Pitch.Letter, seconds: Number, isSingle: Bool),
                           _ second: Move,
                           at seconds: Number,
                           sameInstant: Bool) -> Int {
        if sameInstant {
            return HarpPedals.Foot.areAdjacent(first.letter, second.letter) ? Self.adjacentPairCost : Self.impossibleCost
        }

        let isSamePedal = first.isSingle && first.letter == second.letter
        let limit = (isSamePedal ? rules.samePedalTime : rules.changeTime).duration.numberValue

        return seconds - first.seconds < limit ? Self.warningCost : 0
    }

    //
    // The cost of a move at a candidate, by itself: away from the affected note, off the beat,
    // or while a wire string of its letter still rings.
    //
    private func _placementCost(_ move: Move,
                                at index: Int) -> Int {
        let (time, seconds) = candidates[index]
        var cost = time == move.upper ? 0 : Self.notAtAffectedNoteCost

        cost -= 3 * beatStrength(time)

        if !attackTimes.contains(time.number) {
            cost -= 2
        }

        if _wireRings(move.letter, at: seconds) {
            cost += Self.warningCost
        }

        if _gutRings(move.letter, at: seconds) {
            cost += Self.gutRingCost
        }

        return cost
    }

    //
    // Each written note's needed positions, by letter, from every pitch it sounds; a note whose
    // pitches can't all be covered is left out.
    //
    private func _requirements() -> [NoteID: [Pitch.Letter: HarpPedals.Position]] {
        var requirements: [NoteID: [Pitch.Letter: HarpPedals.Position]] = [:]
        var excluded: Set<NoteID> = []

        for traced in notes where !excluded.contains(traced.sourceNoteID) {
            if let from,
               let attack = writtenAttacks[traced.sourceNoteID],
               attack < from {
                continue
            }

            var positions = requirements[traced.sourceNoteID] ?? [:]

            for pitch in [traced.note.startPitch, traced.note.endPitch] {
                guard let position = HarpPedals.Position(pitch.accidental),
                      positions[pitch.letter].map({ $0 == position }) ?? true
                else {
                    excluded.insert(traced.sourceNoteID)
                    break
                }

                positions[pitch.letter] = position
            }

            requirements[traced.sourceNoteID] = excluded.contains(traced.sourceNoteID) ? nil : positions
        }

        return requirements
    }

    //
    // When a written note's requirements start: the latest candidate at or before the earliest
    // time it sounds and its written attack, or else the start (`from`, or time zero).
    //
    private func _requirementTime(_ noteID: NoteID) -> TimeType? {
        guard let attack = writtenAttacks[noteID]
        else { return nil }

        guard let seconds = earliestSeconds[noteID]
        else { return attack }

        return HarpPedalCandidates.latest(in: candidates,
                                          atOrBefore: seconds,
                                          attack: attack) ?? from ?? .zero
    }

    //
    // The candidate (by index) for each of one foot's moves, in window order: a dynamic program
    // over the moves, each at or after the one before, minimizing the placement costs and the
    // costs between consecutive moves. Equal costs go to the later candidate.
    //
    private func _schedule(_ moves: [Move],
                           foot: HarpPedals.Foot) -> [Int] {
        guard !moves.isEmpty
        else { return [] }

        let windows = moves.map { move in
            let indices = _candidates(move)

            return indices.isEmpty ? [candidates.lastIndex { $0.time <= move.upper } ?? 0] : indices
        }
        let previous = previousChanges[foot].map { change in
            (letter: change.letters.first ?? moves[0].letter,
             seconds: change.seconds,
             isSingle: change.letters.count == 1)
        }
        var costs: [[Int]] = [windows[0].map { index in
            _placementCost(moves[0], at: index)
                + (previous.map { _pairCost($0, moves[0], at: candidates[index].seconds, sameInstant: false) } ?? 0)
        }]
        var back: [[Int]] = [Array(repeating: -1, count: windows[0].count)]

        for step in moves.indices.dropFirst() {
            var row: [Int] = []
            var backRow: [Int] = []

            for index in windows[step] {
                var best = Int.max
                var bestPrevious = 0

                for (position, previousIndex) in windows[step - 1].enumerated() where previousIndex <= index {
                    let first = (letter: moves[step - 1].letter, seconds: candidates[previousIndex].seconds, isSingle: true)
                    let cost = costs[step - 1][position] + _pairCost(first,
                                                                     moves[step],
                                                                     at: candidates[index].seconds,
                                                                     sameInstant: previousIndex == index)

                    if cost <= best {
                        best = cost
                        bestPrevious = position
                    }
                }

                if best == Int.max {
                    //
                    // No earlier candidate for the move before: take its last, out of order.
                    //
                    bestPrevious = windows[step - 1].count - 1
                    best = costs[step - 1][bestPrevious] + Self.impossibleCost
                }

                row.append(best + _placementCost(moves[step], at: index))
                backRow.append(bestPrevious)
            }

            costs.append(row)
            back.append(backRow)
        }

        let last = costs[costs.count - 1]
        var position = last.indices.reversed().min { last[$0] < last[$1] } ?? 0
        var result: [Int] = []

        for step in moves.indices.reversed() {
            result.append(windows[step][position])
            position = back[step][position]
        }

        return result.reversed()
    }

    //
    // Whether moving `letter`'s pedal at `seconds` would buzz against a wire string of that letter
    // still ringing, as the checks judge it: its last attack before then is under `wireRingTime`
    // earlier, the first notes at or after then don't replay it, and no muffle damps it between.
    //
    private func _wireRings(_ letter: Pitch.Letter,
                            at seconds: Number) -> Bool {
        let after = noteSeconds.partitioningIndex { $0 >= seconds }

        let wireTop = HarpString(rules.wireStringTop)
        let isWireStringOfLetter = { (traced: Work.TracedNote<TimeType, Pitch>) in
            traced.note.startPitch.letter == letter && HarpString(traced.note.startPitch) <= wireTop
        }

        guard let last = notes[..<after].lastIndex(where: isWireStringOfLetter),
              seconds - noteSeconds[last] < rules.wireRingTime.duration.numberValue
        else { return false }

        let replayed = after < notes.endIndex ? notes[after...].prefix { $0.note.attack == notes[after].note.attack } : []
        let string = HarpString(notes[last].note.startPitch)

        return !replayed.contains { HarpString($0.note.startPitch) == string }
            && !muffles.damps(string, after: noteSeconds[last], through: seconds, wireStringTop: rules.wireStringTop)
    }
}

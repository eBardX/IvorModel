// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

//
// Works out a harp part's pedal settings (see
// `Work.pedalHarpPart(_:from:rules:addingMuffles:allowingRespelling:)`).
//
// With the spelling fixed, which pedal moves happen isn't a choice: each letter moves exactly
// when the position its notes need switches. What's chosen is when each move falls, within its
// window (after the last note needing the old position, up to and including the first needing
// the new one), and so which moves share an entry. The choice is made per foot, since the timing
// rules are about one foot, as are the rules on which two pedals can move together: a dynamic
// program over each foot's moves, in window order, choosing among candidate times (the written
// attacks and releases of the part's notes), with the checks' findings as costs.
//
// No foot ever moves two pedals at once, adjacent or not. Where the notes would force it, some of
// them are left uncovered instead (see `separated()`), and the checks report them. The one rule
// that takes both feet, no more than two pedals at once, follows from that. So the result covers
// every note that one pedal per foot can cover, and keeps the timing warnings few.
//
// Requirements are read from the rendered notes, traced to their written notes, at the earliest
// time each written note sounds: every pitch it sounds needs its letter's pedal from then on. A
// requirement is placed at the latest candidate at or before then (and at or before the note's
// written attack), so a grace note before the beat is covered by a change before it; with no
// such candidate, at the start, whose setting covers a lead-in. A note whose own
// pitches can't all be covered (a double accidental, or one letter in two positions), or whose
// letter another note at the same time needs elsewhere, is left uncovered; the checks report it.
//
// With the spelling free, the search in `respelled(accepting:)` tries other spellings, planning the
// pedaling again for each. `startPitches` and `endPitches` hold the rendered notes' pitches as now
// spelled; the notes themselves keep the spelling they came with.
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

        let seconds = sorted.map { noteSeconds($0.note.attack) }
        var requirementTimes: [NoteID: TimeType] = [:]
        var sourceIndices: [NoteID: [Int]] = [:]

        for (index, traced) in sorted.enumerated() {
            sourceIndices[traced.sourceNoteID, default: []].append(index)
        }

        for (noteID, indices) in sourceIndices {
            guard let attack = writtenAttacks[noteID],
                  let first = indices.first,
                  from.map({ attack >= $0 }) ?? true
            else { continue }

            requirementTimes[noteID] = HarpPedalCandidates.latest(in: candidates,
                                                                  atOrBefore: seconds[first],
                                                                  attack: attack) ?? from ?? .zero
        }

        self.candidates = candidates
        self.candidateScores = candidates.map { time, _ in
            3 * beatStrength(time) + (attackTimes.contains(time.number) ? 0 : 2)
        }
        self.endPitches = sorted.map(\.note.endPitch)
        self.from = from
        self.muffles = muffles
        self.noteSeconds = seconds
        self.notes = sorted
        self.previousChanges = previousChanges
        self.requirementTimes = requirementTimes
        self.rules = rules
        self.sourceIndices = sourceIndices
        self.start = start
        self.startPitches = sorted.map(\.note.startPitch)
        self.timeline = Timeline(candidateSeconds: candidates.map(\.seconds),
                                 noteSeconds: seconds,
                                 rules: rules)
    }

    // MARK: Internal Instance Properties

    internal let candidates: [(time: TimeType, seconds: Number)]

    //
    // How good a place each candidate is for a move, whatever the move: on a strong beat, or at a
    // rest.
    //
    internal let candidateScores: [Int]

    internal let from: TimeType?
    internal let muffles: RenderedHarpMuffles

    //
    // The rendered notes in attack order, with their attacks in seconds.
    //
    internal let notes: [Work.TracedNote<TimeType, Pitch>]

    internal let noteSeconds: [Number]
    internal let previousChanges: [HarpPedals.Foot: (seconds: Number, letters: [Pitch.Letter])]

    //
    // When each written note's requirements start: the latest candidate at or before the earliest
    // time it sounds and its written attack, or else the start (`from`, or time zero). A note
    // before `from` has none.
    //
    internal let requirementTimes: [NoteID: TimeType]

    internal let rules: HarpPedalRules

    //
    // Each written note's rendered notes, by index into `notes`, in attack order.
    //
    internal let sourceIndices: [NoteID: [Int]]

    internal let start: HarpPedals
    internal let timeline: Timeline

    //
    // The rendered notes' end pitches, as now spelled.
    //
    internal var endPitches: [Pitch]

    //
    // The notes left uncovered so that no foot moves two pedals at once.
    //
    internal var omittedNoteIDs: Set<NoteID> = []

    //
    // The respelled notes: for each, the new spelling of each of its pitches that has one.
    //
    internal var spelling: [NoteID: [Pitch: Pitch]] = [:]

    //
    // The rendered notes' start pitches, as now spelled.
    //
    internal var startPitches: [Pitch]
}

// MARK: -

extension HarpPedaler {

    // MARK: Internal Instance Methods

    //
    // The pedal settings from the start on: the starting setting at the start (time zero, or
    // `from`), then an entry wherever moves fall. No entry moves two pedals on one foot.
    //
    internal func entries() -> [(time: TimeType, pedals: HarpPedals)] {
        entries(of: separated().plan())
    }

    internal func entries(of plan: Plan) -> [(time: TimeType, pedals: HarpPedals)] {
        var pedals = plan.setting
        var entries = [(time: from ?? .zero, pedals: pedals)]

        for (index, group) in Dictionary(grouping: plan.moves, by: \.index).sorted(by: { $0.key < $1.key }) {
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

    //
    // The moves the notes need as now spelled, and when each falls. One foot may have two at once,
    // where the notes force it, unless this pedaler is `separated()`.
    //
    internal func plan() -> Plan {
        let requirements = requirements()
        let (setting, moves, conflictCount) = _moves(requirements.met)
        let (placed, cost) = schedule(moves)

        return Plan(cost: cost,
                    moves: placed,
                    setting: setting,
                    uncoveredCount: requirements.unmet.count + conflictCount)
    }

    //
    // What each written note needs, in order of first sounding: each letter's position, from every
    // pitch it sounds. `unmet` are the notes whose pitches can't all be covered, and those left
    // uncovered on purpose.
    //
    internal func requirements() -> (met: [Requirement], unmet: [NoteID]) {
        var met: [Requirement] = []
        var unmet: [NoteID] = []

        for (index, traced) in notes.enumerated() where sourceIndices[traced.sourceNoteID]?.first == index {
            let noteID = traced.sourceNoteID

            guard let time = requirementTimes[noteID]
            else { continue }

            if !omittedNoteIDs.contains(noteID),
               let positions = _positions(noteID) {
                met.append(Requirement(noteID: noteID,
                                       positions: positions,
                                       time: time))
            } else {
                unmet.append(noteID)
            }
        }

        return (met, unmet)
    }

    // MARK: Private Instance Methods

    //
    // The starting setting, the moves after it, and how many of the notes can't be covered since
    // another at the same time needs their letter elsewhere.
    //
    private func _moves(_ requirements: [Requirement]) -> (setting: HarpPedals, moves: [Move], conflictCount: Int) {
        var conflicts: Set<NoteID> = []
        var setting = start
        var moves: [Move] = []

        for letter in HarpPedals.letters {
            let list = requirements.needing(letter)

            guard let first = list.first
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
                else { conflicts.insert(requirement.noteID); continue }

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

        return (setting, moves, conflicts.count)
    }

    //
    // The position a written note needs of each letter it sounds, or `nil` if its pitches can't all
    // be covered.
    //
    private func _positions(_ noteID: NoteID) -> [Pitch.Letter: HarpPedals.Position]? {
        var positions: [Pitch.Letter: HarpPedals.Position] = [:]

        for index in sourceIndices[noteID] ?? [] {
            for pitch in [startPitches[index], endPitches[index]] {
                guard let position = HarpPedals.Position(pitch.accidental),
                      positions[pitch.letter].map({ $0 == position }) ?? true
                else { return nil }

                positions[pitch.letter] = position
            }
        }

        return positions
    }
}

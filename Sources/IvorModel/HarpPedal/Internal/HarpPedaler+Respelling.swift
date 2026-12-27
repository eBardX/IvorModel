// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTuning

//
// The search for a spelling that makes a part easier to pedal. A pedal moves whenever the notes of
// its letter switch position, so a move goes away only when every note of a run (those, one after
// another, that need the pedal in one position) is respelled: the search respells whole runs, each
// time the one that makes the pedaling cheapest, until none makes it cheaper.
//
extension HarpPedaler {

    // MARK: Internal Instance Methods

    //
    // This pedaler with the spelling that makes its pedaling cheapest, as far as respelling one run
    // at a time finds it. `accepts` is whether a written note can take the new spellings given, by
    // its pitch now.
    //
    internal func respelled(accepting accepts: (NoteID, [Pitch: Pitch]) -> Bool) -> Self {
        var best = self
        var bestCost = cost
        var isImproved = true

        while isImproved {
            let current = best

            isImproved = false

            for run in current._runs() {
                for pitchClass in run.pitchClass.otherPedalSpellings {
                    guard let trial = current._respelling(run, as: pitchClass, accepting: accepts)
                    else { continue }

                    let cost = trial.cost

                    if cost < bestCost {
                        best = trial
                        bestCost = cost
                        isImproved = true
                    }
                }
            }
        }

        return best
    }

    // MARK: Private Type Properties

    //
    // What a pedal move and a respelled note cost beside the schedule's own costs, all of them below
    // any warning's: saving a move is worth respelling several notes, but nothing is respelled for
    // no gain. A note respelled with a sharp costs more, since flats leave the strings open, where
    // they ring more.
    //
    private static var moveCost: Int {
        20
    }

    private static var respelledNoteCost: Int {
        1
    }

    private static var sharpenedNoteCost: Int {
        2
    }

    // MARK: Private Instance Properties

    private var cost: Int {
        let plan = plan()

        return plan.totalCost
            + Self.moveCost * plan.moves.count
            + spelling.values.reduce(0) { cost, pitches in
                cost + (pitches.values.contains { $0.accidental == .sharp } ? Self.sharpenedNoteCost : Self.respelledNoteCost)
            }
    }

    // MARK: Private Instance Methods

    //
    // Whether any of the rendered notes at `indices`, respelled from `original`, now shares a string
    // with a note it attacks with, when they had one each.
    //
    private func _collides(_ indices: [Int],
                           from original: Self) -> Bool {
        indices.contains { index in
            let string = HarpString(startPitches[index])
            let oldString = HarpString(original.startPitches[index])
            let attack = notes[index].note.attack

            func collides(_ other: Int) -> Bool {
                HarpString(startPitches[other]) == string && HarpString(original.startPitches[other]) != oldString
            }

            return notes[..<index].indices.reversed().prefix { notes[$0].note.attack == attack }.contains(where: collides)
                || notes[(index + 1)...].indices.prefix { notes[$0].note.attack == attack }.contains(where: collides)
        }
    }

    //
    // This pedaler with the notes of `run` spelled as `pitchClass`, or `nil` if one of them can't
    // be.
    //
    private func _respelling(_ run: Run,
                             as pitchClass: PitchClass,
                             accepting accepts: (NoteID, [Pitch: Pitch]) -> Bool) -> Self? {
        var result = self
        var respelledIndices: [Int] = []

        for noteID in run.noteIDs {
            var noteSpelling = spelling[noteID] ?? [:]

            for index in sourceIndices[noteID] ?? [] {
                let note = notes[index].note

                for (written, current) in [(note.startPitch, startPitches[index]), (note.endPitch, endPitches[index])] {
                    guard current.pitchClass == run.pitchClass
                    else { continue }

                    guard let pitch = current.respelled(as: pitchClass)
                    else { return nil }

                    noteSpelling[written] = pitch == written ? nil : pitch
                }

                let startPitch = noteSpelling[note.startPitch] ?? note.startPitch

                if startPitch != startPitches[index] {
                    respelledIndices.append(index)
                }

                result.startPitches[index] = startPitch
                result.endPitches[index] = noteSpelling[note.endPitch] ?? note.endPitch
            }

            guard accepts(noteID, noteSpelling)
            else { return nil }

            result.spelling[noteID] = noteSpelling.isEmpty ? nil : noteSpelling
        }

        return result._collides(respelledIndices, from: self) ? nil : result
    }

    //
    // The runs of this pedaler's notes as now spelled, the shortest first, then the earliest: of
    // equal results, the search keeps the first.
    //
    private func _runs() -> [Run] {
        let (met, unmet) = requirements()
        var runs: [Run] = []

        for letter in HarpPedals.letters {
            var last: Run?

            for (noteID, position, time) in met.needing(letter) {
                if last?.pitchClass.accidental == position.accidental {
                    last?.noteIDs.append(noteID)
                } else {
                    last.map { runs.append($0) }
                    last = Run(pitchClass: PitchClass(letter: letter, accidental: position.accidental),
                               time: time,
                               noteIDs: [noteID])
                }
            }

            last.map { runs.append($0) }
        }

        for noteID in unmet {
            guard let time = requirementTimes[noteID]
            else { continue }

            var pitchClasses: [PitchClass] = []

            for index in sourceIndices[noteID] ?? [] {
                for pitch in [startPitches[index], endPitches[index]] where !pitchClasses.contains(pitch.pitchClass) {
                    pitchClasses.append(pitch.pitchClass)
                }
            }

            runs += pitchClasses.map { Run(pitchClass: $0, time: time, noteIDs: [noteID]) }
        }

        return runs.enumerated()
            .sorted { ($0.element.noteIDs.count, $0.element.time, $0.offset) < ($1.element.noteIDs.count, $1.element.time, $1.offset) }
            .map(\.element)
    }
}

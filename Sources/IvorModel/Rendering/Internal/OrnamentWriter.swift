// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers
internal import XestiTools

//
// Works out the plain notes that sound the same as some notes' ornaments (see
// `Work.writeOutOrnaments(of:)`).
//
// Everything is rendered as it is, and the notes chosen take on what they sound. What's left has to
// go on sounding the same beside them, so:
//
// - Everything that shares out the time around one moment is written out together: the figures
//   before the notes that attack then, the figures after those that end then, and the rolls. Each
//   moves the notes the others go by.
// - A figure or roll that isn't written out takes its time again when the work is rendered, so a
//   written-out note keeps that time: its first note starts where the note did, or its last ends
//   where the note did.
// - A written-out note that happens to start or end at some other figure's moment would be taken
//   for one of that figure's neighbors, so that figure is written out too.
//
internal struct OrnamentWriter<TimeType: RenderableTime, PitchType: RenderablePitch> {

    // MARK: Internal Type Aliases

    internal typealias Moment = Renderer<TimeType, PitchType>.Moment
    internal typealias Notes = NoteTable<TimeType, PitchType>

    // MARK: Internal Initializers

    internal init(renderer: Renderer<TimeType, PitchType>,
                  noteIDs: Set<NoteID>) {
        let planned = renderer.planned()

        self.moments = []
        self.ornaments = []
        self.signedMoments = Self._signedMoments(of: renderer)
        self.renderer = planned

        for (index, source) in renderer.sources.enumerated() where noteIDs.contains(source.noteID) {
            if source.ornamentation?.ornament != nil {
                ornaments.insert(index)
            }

            if source.ornamentation?.graceBefore != nil || source.ornamentation?.arpeggio != nil {
                moments.insert(Self._attack(source))
            }

            if source.ornamentation?.graceAfter != nil {
                moments.insert(Self._release(source))
            }
        }

        _grow()
    }

    // MARK: Internal Instance Properties

    internal let renderer: Renderer<TimeType, PitchType>

    //
    // The moments whose figures and rolls are written out.
    //
    internal private(set) var moments: Set<Moment>

    //
    // The notes whose trill, mordent or tremolo is written out.
    //
    internal private(set) var ornaments: Set<Int>

    // MARK: Private Instance Properties

    //
    // Every moment with a figure or a roll.
    //
    private let signedMoments: Set<Moment>
}

// MARK: -

extension OrnamentWriter {

    // MARK: Internal Instance Methods

    //
    // What stands for each note that changes.
    //
    internal func replacements() -> [Replacement] {
        var renderer = renderer

        return renderer.sources.indices.compactMap { _replacement(of: $0, using: &renderer) }
    }

    // MARK: Private Type Methods

    private static func _attack(_ source: Renderer<TimeType, PitchType>.Source) -> Moment {
        Moment(part: source.part, time: source.attack)
    }

    private static func _release(_ source: Renderer<TimeType, PitchType>.Source) -> Moment {
        Moment(part: source.part, time: source.release)
    }

    private static func _signedMoments(of renderer: Renderer<TimeType, PitchType>) -> Set<Moment> {
        var moments: Set<Moment> = []

        for source in renderer.sources {
            if source.ornamentation?.graceBefore != nil || source.ornamentation?.arpeggio != nil {
                moments.insert(_attack(source))
            }

            if source.ornamentation?.graceAfter != nil {
                moments.insert(_release(source))
            }
        }

        return moments
    }

    // MARK: Private Instance Methods

    //
    // Adds what has to be written out along with what's chosen, until there's nothing more.
    //
    private mutating func _grow() {
        while true {
            var newMoments = moments
            var newOrnaments = ornaments

            for index in renderer.sources.indices where _isAffected(index) {
                let source = renderer.sources[index]
                let ornamentation = source.ornamentation

                //
                // A note left no time by its neighbors can't host what stays on it.
                //
                if renderer.starts[index] >= renderer.ends[index] {
                    newMoments.formUnion([Self._attack(source), Self._release(source)])
                }

                //
                // A trill doesn't fill a tied grace note's time, and takes its step from the key at
                // its written time.
                //
                if ornamentation?.ornament != nil,
                   (moments.contains(Self._attack(source))
                    && (ornamentation?.graceBefore?.isTiedToMainNote ?? false || renderer.starts[index] < source.attack))
                   || (moments.contains(Self._release(source)) && ornamentation?.graceAfter?.isTiedToMainNote ?? false) {
                    newOrnaments.insert(index)
                }
            }

            let replacements = replacements()

            newMoments.formUnion(_splitChordReleases(replacements))

            for replacement in replacements {
                let source = replacement.source

                for note in replacement.notes {
                    for (time, own) in [(note.rendered.start, source.attack), (note.rendered.end, source.release)] where time != own {
                        if let time = TimeType(number: time) {
                            newMoments.insert(Moment(part: source.part, time: time.number))
                        }
                    }
                }
            }

            newMoments.formIntersection(signedMoments)

            guard newMoments != moments || newOrnaments != ornaments
            else { return }

            moments = newMoments
            ornaments = newOrnaments
        }
    }

    private func _isAffected(_ index: Int) -> Bool {
        let source = renderer.sources[index]

        return ornaments.contains(index) || moments.contains(Self._attack(source)) || moments.contains(Self._release(source))
    }

    //
    // The notes that stand for one note, with the ornaments that stay: a figure or roll at its
    // attack on the first, a figure after it on the last. The first on the main pitch keeps its
    // ID. `nil` if nothing about the note changes. `renderer` is working space.
    //
    private func _replacement(of index: Int,
                              using renderer: inout Renderer<TimeType, PitchType>) -> Replacement? {
        guard _isAffected(index)
        else { return nil }

        let source = self.renderer.sources[index]
        let ornamentation = source.ornamentation
        let writesAttack = moments.contains(Self._attack(source))
        let writesRelease = moments.contains(Self._release(source))
        let writesOrnament = ornaments.contains(index)

        renderer.sources[index].ornamentation = Notes.Ornamentation(graceBefore: writesAttack ? ornamentation?.graceBefore : nil,
                                                                    graceAfter: writesRelease ? ornamentation?.graceAfter : nil,
                                                                    ornament: writesOrnament ? ornamentation?.ornament : nil)

        if !writesAttack {
            renderer.beforeEvents[index] = []
        }

        if !writesRelease {
            renderer.afterEvents[index] = []
        }

        var notes = renderer.renderedNotes(of: index,
                                           extendingTo: (writesAttack ? nil : source.attack,
                                                         writesRelease ? nil : source.release)).map { note in
            Replacement.Note(isMainPitch: !(note.extras?.contains(.ornamentNote) ?? false),
                             rendered: note,
                             noteID: NoteID())
        }

        if let main = notes.firstIndex(where: \.isMainPitch) ?? notes.indices.first {
            notes[main].noteID = source.noteID
        }

        let first = notes.firstIndex { $0.rendered.start == source.attack }
        let last = notes.lastIndex { $0.rendered.end == source.release }
        let staysAtAttack = writesAttack ? nil : ornamentation
        let staysAtRelease = writesRelease ? nil : ornamentation?.graceAfter

        if !writesOrnament,
           let ornament = ornamentation?.ornament,
           let main = notes.firstIndex(where: \.isMainPitch) {
            notes[main].ornamentation = Notes.Ornamentation(ornament: ornament)
        }

        if let first,
           staysAtAttack?.graceBefore != nil || staysAtAttack?.arpeggio != nil {
            notes[first].ornamentation = Notes.Ornamentation(graceBefore: staysAtAttack?.graceBefore,
                                                             graceAfter: nil,
                                                             ornament: notes[first].ornamentation?.ornament,
                                                             arpeggio: staysAtAttack?.arpeggio)
        }

        if let last,
           let staysAtRelease {
            let kept = notes[last].ornamentation

            notes[last].ornamentation = Notes.Ornamentation(graceBefore: kept?.graceBefore,
                                                            graceAfter: staysAtRelease,
                                                            ornament: kept?.ornament,
                                                            arpeggio: kept?.arpeggio)
        }

        //
        // A note whose figures and rolls are its neighbors', and only border it, may come out as it
        // was.
        //
        if notes.count == 1,
           notes[0].rendered.start == source.attack,
           notes[0].rendered.end == source.release,
           notes[0].ornamentation == ornamentation.map({ Notes.Ornamentation(graceBefore: $0.graceBefore,
                                                                             graceAfter: $0.graceAfter,
                                                                             ornament: $0.ornament,
                                                                             arpeggio: $0.arpeggio) }).flatMap({ $0.isEmpty ? nil : $0 }) {
            return nil
        }

        return Replacement(notes: notes,
                           source: source)
    }

    //
    // The releases of the chords that `replacements` split. A figure after a note shortens the
    // notes that share both its attack and its release, so once one of those has its last note
    // start apart from the others', the figure can't stay.
    //
    private func _splitChordReleases(_ replacements: [Replacement]) -> Set<Moment> {
        var lastStarts: [NoteID: Number?] = [:]

        for replacement in replacements {
            lastStarts[replacement.source.noteID] = .some(replacement.notes.last { $0.rendered.end == replacement.source.release }?.rendered.start)
        }

        var releases: Set<Moment> = []

        for replacement in replacements {
            let source = replacement.source
            let chord = (renderer.attacks[Self._attack(source)] ?? []).map { renderer.sources[$0] }.filter { $0.release == source.release }

            if chord.contains(where: { $0.ornamentation?.graceAfter != nil }),
               Set(chord.map { lastStarts[$0.noteID] ?? $0.attack }).count > 1 {
                releases.insert(Self._release(source))
            }
        }

        return releases
    }
}

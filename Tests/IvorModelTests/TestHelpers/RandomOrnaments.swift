// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers
import XestiTools

//
// Makes standard score works of two parts, one of two strands, crowded with ornaments of every kind,
// so that figures, rolls and trills often fall on the same moments: the same work for the same
// `seed`.
//
struct RandomOrnaments: RandomNumberGenerator {
    private var state: UInt64

    init(seed: Int) {
        self.state = UInt64(seed) &* 0x9e3779b97f4a7c15 | 1
    }

    mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17

        return state &* 0x2545f4914f6cdd1d
    }

    //
    // A random choice of the work's notes, never empty.
    //
    mutating func choice(from work: Work) -> Set<NoteID> {
        let noteIDs = work.partIDs.flatMap { partID in
            work.part(partID, as: Part<ScoreTime, Pitch>.self)?.strands.flatMap { $0.noteTable.map(\.noteID) } ?? []
        }
        let odds = Int.random(in: 1...6, using: &self)
        let chosen = noteIDs.filter { _ in _oneIn(odds) }

        return Set(chosen.isEmpty ? [noteIDs[0]] : chosen)
    }

    mutating func work() throws -> Work {
        try renderingWork([renderingStrandedPart([_strand([.c4, .d4, .e4]), _strand([.g4, .a4, .c5])]),
                           renderingPart(_strand([.c3, .e3, .g3]))])
    }

    private mutating func _amount() -> ScoreNotes.Amount? {
        switch Int.random(in: 0..<4, using: &self) {
        case 0:
            .share(proportion(1, 4))

        case 1:
            .duration(positiveDur(1, 32))

        default:
            nil
        }
    }

    private mutating func _figure() throws -> ScoreNotes.GraceFigure {
        let placement: GracePlacement? = _oneIn(3) ? nil : _oneIn(2) ? .beforeBeat : .onBeat
        let execution = ScoreNotes.GraceExecution(fromPrevious: _amount(), fromMain: _amount(), placement: placement)
        let pitches = Array([Pitch.f5, .g5, .c4, .g4].shuffled(using: &self).prefix(Int.random(in: 1...3, using: &self)))

        return try graceFigure(pitches,
                               isSlashed: _oneIn(2),
                               isTiedToMainNote: _oneIn(4),
                               execution: execution.isEmpty ? nil : execution)
    }

    private mutating func _oneIn(_ count: Int) -> Bool {
        Int.random(in: 0..<count, using: &self) == 0
    }

    private mutating func _ornament() -> ScoreNotes.Ornament? {
        let start: OrnamentStart? = _oneIn(3) ? .partner : nil

        return switch Int.random(in: 0..<4, using: &self) {
        case 0:
            ScoreNotes.Ornament(sign: .trill,
                                partner: .step(.above, written: nil),
                                execution: ScoreNotes.OrnamentExecution(startNote: start, rate: .noteValue(positiveDur(1, 32))))

        case 1:
            ScoreNotes.Ornament(sign: .mordent, partner: .step(.below, written: nil))

        case 2:
            ScoreNotes.Ornament(sign: .tremolo(.measured(1)), partner: .repeat)

        default:
            ScoreNotes.Ornament(sign: .tremolo(.measured(2)), partner: .pitches([.b5]))
        }
    }

    private mutating func _ornamentation() throws -> ScoreNotes.Ornamentation? {
        let ornamentation = try ScoreNotes.Ornamentation(graceBefore: _oneIn(4) ? _figure() : nil,
                                                         graceAfter: _oneIn(5) ? _figure() : nil,
                                                         ornament: _oneIn(4) ? _ornament() : nil,
                                                         arpeggio: _oneIn(3) ? _roll() : nil,
                                                         fermata: _oneIn(12) ? Fermata() : nil)

        return ornamentation.isEmpty ? nil : ornamentation
    }

    private mutating func _roll() -> ScoreNotes.Arpeggio {
        let anchor: ArpeggioAnchor? = _oneIn(3) ? nil : _oneIn(2) ? .lastOnBeat : .firstOnBeat
        let spread: ScoreNotes.ArpeggioExecution.Spread? = _oneIn(2) ? .total(proportion(1, 4)) : nil
        let execution = ScoreNotes.ArpeggioExecution(spread: spread, anchor: anchor)

        return ScoreNotes.Arpeggio(group: _oneIn(4) ? 2 : 1,
                                   direction: _oneIn(2) ? .down : nil,
                                   execution: execution.isEmpty ? nil : execution)
    }

    private mutating func _strand(_ pitches: [Pitch]) throws -> [WrittenNote] {
        var notes: [WrittenNote] = []
        var time = _oneIn(2) ? Number(0) : frac(1, 8)

        for _ in 0..<8 {
            let duration = frac(Int.random(in: 1...4, using: &self), 8)

            if !_oneIn(6) {
                for pitch in pitches.shuffled(using: &self).prefix(Int.random(in: 1...3, using: &self)) {
                    try notes.append(WrittenNote(time, duration, pitch, endPitch: _oneIn(8) ? .f4 : nil, _ornamentation()))
                }
            }

            time += duration
        }

        return notes
    }
}

// © 2026 John Gary Pusey (see LICENSE.md)

internal import Foundation
internal import IvorTiming
internal import XestiNumbers
internal import XestiTools

extension Renderer {

    // MARK: Internal Instance Methods

    //
    // A main note's span, from `start` to `end`, cut into the pieces its ornament sounds: the main
    // note alternating with its partner, then the main note held for the rest. With no ornament, or
    // a partner that can't be found, the note is one piece.
    //
    // A span fill with a step partner is the odd number of equal notes nearest its time times
    // the rate, at least three, so it starts and ends on the main note (an even number, at least
    // two, when it starts on the partner); with a repeated or written partner, it's equal notes
    // at the rate. A count sounds the partner that many times at the rate, compressed if needed
    // to fit half the note. With an acceleration, each note is longer or shorter than the one
    // before by the same factor, from the rate to that multiple of it, and a span takes as many
    // notes as that allows.
    //
    internal func pieces(of index: Int,
                         from start: Number,
                         to end: Number) -> [Piece] {
        let source = sources[index]
        let plain = [Piece(end: end, partner: nil, start: start)]

        guard let ornament = source.ornamentation?.ornament
        else { return plain }

        let ornamentRules = _rules(for: ornament,
                                   part: source.part)
        let noteLength = _noteLength(of: ornament,
                                     rules: ornamentRules,
                                     at: start)

        guard let partner = _partner(of: ornament,
                                     source: source,
                                     rules: ornamentRules),
              noteLength > 0
        else { return plain }

        let execution = ornament.execution
        let startsOnPartner = (execution?.startNote ?? ornamentRules?.startNote ?? RenderingDefaults.ornamentStart) == .partner
        let isRepeat = if case .repeat = ornament.partner { true } else { false }
        let pattern = _pattern(of: ornament,
                               extent: execution?.extent ?? ornamentRules?.extent ?? Self._defaultExtent(of: ornament),
                               startsOnPartner: startsOnPartner,
                               length: end - start,
                               noteLength: noteLength)
        var pieces: [Piece] = []
        var time = start

        for (isPartner, length) in pattern {
            pieces.append(Piece(end: time + length,
                                partner: isPartner && !isRepeat ? partner : nil,
                                start: time))

            time += length
        }

        if time < end {
            if let last = pieces.last,
               last.partner == nil {
                pieces[pieces.count - 1].end = end
            } else {
                pieces.append(Piece(end: end, partner: nil, start: time))
            }
        }

        return pieces.isEmpty ? plain : pieces
    }

    // MARK: Private Type Methods

    //
    // How many notes fill a span that would hold `notes` at a steady rate, before rounding: the
    // number whose lengths (see `_relativeLengths(_:_:)`) add up to it. The lengths between the
    // first and last average `(1 - 1 / acceleration) / ln(acceleration)`, near enough.
    //
    private static func _acceleratedCount(_ notes: Number,
                                          _ acceleration: Double) -> Number {
        let last = 1 / acceleration
        let average = (1 - last) / log(acceleration)

        return Number(floatLiteral: 1 + (notes.doubleValue - (1 + last) / 2) / average)
    }

    //
    // A trill, a tremolo and an ornament with no sign fill their note; a mordent sounds its
    // partner once.
    //
    private static func _defaultExtent(of ornament: NoteTable<TimeType, PitchType>.Ornament) -> OrnamentExtent {
        if case .mordent? = ornament.sign {
            .count(AlternationCount(uintValue: 1).require())
        } else {
            .span(Proportion(numberValue: 1).require())
        }
    }

    private static func _evenNear(_ value: Number) -> Int {
        max(2, _nearest(value / 2) * 2)
    }

    //
    // The integer nearest `value`.  A length under a tempo map entry can be inexact, so the
    // rounded value is made exact before it's taken as an integer.
    //
    private static func _nearest(_ value: Number) -> Int {
        round(value).exact.intValue
    }

    private static func _oddNear(_ value: Number) -> Int {
        max(3, _nearest((value - 1) / 2) * 2 + 1)
    }

    //
    // The lengths of `count` notes, each the same multiple of the one before, the last
    // `1 / acceleration` of the first. The first is 1.
    //
    private static func _relativeLengths(_ count: Int,
                                         _ acceleration: Double) -> [Double] {
        (0..<count).map { pow(acceleration, -Double($0) / Double(max(1, count - 1))) }
    }

    //
    // `total` shared out in proportion to `lengths`. The shares are rounded, far more finely than
    // the shortest of them, so that they're rational, and add up to it exactly.
    //
    private static func _share(_ total: Number,
                               _ lengths: [Double]) -> [Number] {
        let scale = 100_000 * lengths.count
        let sum = lengths.reduce(0, +)
        var elapsed = 0.0
        var previous = 0

        return lengths.indices.map { index in
            elapsed += lengths[index]

            let next = index == lengths.indices.last ? scale : Int((elapsed / sum * Double(scale)).rounded())

            defer { previous = next }

            return total * Number(numerator: next - previous,
                                  denominator: scale)
        }
    }

    // MARK: Private Instance Methods

    //
    // How long each alternating note lasts: the execution's rate, then — except for a measured
    // tremolo, which follows its strokes — the rules', then 12 notes per second.
    //
    private func _noteLength(of ornament: NoteTable<TimeType, PitchType>.Ornament,
                             rules: OrnamentRules?,
                             at time: Number) -> Number {
        switch ornament.execution?.rate {
        case let .noteValue(length):
            return TimeType.number(of: length.duration)

        case let .perSecond(rate):
            return clock.length(1 / rate.numberValue, time)

        case nil:
            break
        }

        if case let .tremolo(.measured(strokes))? = ornament.sign {
            return clock.subdivision(strokes) ?? clock.length(1 / RenderingDefaults.ornamentRate.numberValue, time)
        }

        return clock.length(1 / (rules?.rate ?? RenderingDefaults.ornamentRate).numberValue, time)
    }

    //
    // The pitches the main note alternates with: a step partner's written pitch, else the step
    // its rule gives from the start pitch (the execution's rule, the rules', or the diatonic step
    // in the key); the main pitch, for a repeat; or the written pitches.
    //
    private func _partner(of ornament: NoteTable<TimeType, PitchType>.Ornament,
                          source: Source,
                          rules: OrnamentRules?) -> [PitchType]? {
        switch ornament.partner {
        case let .pitches(pitches):
            return pitches

        case .repeat:
            return [source.startPitch]

        case let .step(side, written):
            if let written {
                return [written]
            }

            let rule = ornament.execution?.partnerRule ?? rules?.partnerRule ?? RenderingDefaults.partnerRule

            return source.startPitch.partner(on: side,
                                             rule: rule,
                                             key: clock.key(source.attack)).map { [$0] }
        }
    }

    //
    // The notes the alternation sounds: whether each is the partner, and how long it lasts.
    //
    private func _pattern(of ornament: NoteTable<TimeType, PitchType>.Ornament,
                          extent: OrnamentExtent,
                          startsOnPartner: Bool,
                          length: Number,
                          noteLength: Number) -> [(isPartner: Bool, length: Number)] {
        let acceleration = ornament.execution?.acceleration.flatMap { $0.numberValue == 1 ? nil : $0.numberValue.doubleValue }
        let lengths: [Number]

        switch extent {
        case let .count(alternations):
            let partners = Int(alternations.uintValue)
            let count = startsOnPartner ? 2 * partners - 1 : 2 * partners
            let maximum = RenderingDefaults.mordentMaximumShare.numberValue * length

            if let acceleration {
                let relative = Self._relativeLengths(count, acceleration)
                let total = noteLength * Number(floatLiteral: relative.reduce(0, +)).exact

                lengths = Self._share(min(total, maximum), relative)
            } else {
                lengths = Array(repeating: min(noteLength, maximum / Number(count)), count: count)
            }

        case let .span(share):
            let fill = share.numberValue * length
            let steady = fill / noteLength
            let notes = acceleration.map { Self._acceleratedCount(steady, $0) } ?? steady
            let count = switch ornament.partner {
            case .pitches:
                max(2, Self._nearest(notes))

            case .repeat:
                max(1, Self._nearest(notes))

            case .step where startsOnPartner:
                Self._evenNear(notes)

            case .step:
                Self._oddNear(notes)
            }

            lengths = if let acceleration {
                Self._share(fill, Self._relativeLengths(count, acceleration))
            } else {
                Array(repeating: fill / Number(count), count: count)
            }
        }

        return lengths.enumerated().map { index, length in
            (index.isMultiple(of: 2) == startsOnPartner, length)
        }
    }

    //
    // The rules for an ornament's kind: a trill's, a mordent's or a tremolo's; with no sign, the
    // trill rules for a step partner, else the tremolo rules. A measured tremolo's rate comes
    // from its strokes, not the rules (see `_noteLength`).
    //
    private func _rules(for ornament: NoteTable<TimeType, PitchType>.Ornament,
                        part: Int) -> OrnamentRules? {
        let partRules = rules[part]

        switch ornament.sign {
        case .mordent:
            return partRules.mordent

        case .tremolo:
            return partRules.tremolo

        case .trill:
            return partRules.trill

        case nil:
            if case .step = ornament.partner {
                return partRules.trill
            }

            return partRules.tremolo
        }
    }
}

// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import XestiNumbers

extension Renderer {

    // MARK: Internal Instance Methods

    //
    // How far apart a roll's tones start when nothing says: the chord's shortest tone divided by
    // its number of tones, at most 60 milliseconds.
    //
    internal func defaultRollSpread(shortest: Number,
                                    toneCount: Int,
                                    at attack: Number) -> Number {
        min(shortest / Number(toneCount),
            clock.length(RenderingDefaults.arpeggioMaximumPerTone.duration.numberValue, attack))
    }

    //
    // Rolls each arpeggio: the tones of one part, in any of its strands, that share an attack and
    // a group — a roll spans one performer's hands, never two performers. They're ordered up, or
    // down, by pitch, and each next one starts a spread later — after the first, which stays on
    // the beat, or before the last, which does, for `.lastOnBeat`; notes ending at the attack
    // then end where the roll begins. Every tone is held to its end. A group whose tones disagree
    // takes its direction and execution from its first tone (first strand, then lowest pitch).
    //
    internal mutating func rollArpeggios() {
        for (key, tones) in rolls() {
            _roll(tones, at: key.time)
        }
    }

    //
    // The tones of each roll.
    //
    internal func rolls() -> [RollKey: [Int]] {
        var rolls: [RollKey: [Int]] = [:]

        for (index, source) in sources.enumerated() {
            guard let arpeggio = source.ornamentation?.arpeggio
            else { continue }

            rolls[RollKey(group: arpeggio.group,
                          part: source.part,
                          time: source.attack),
                  default: []].append(index)
        }

        return rolls.filter { $0.value.count > 1 }
    }

    //
    // How far apart a roll's tones start by a rule's `spread`. A total spread is shared among the
    // gaps between tones.
    //
    internal func rollSpread(_ spread: ArpeggioRules.Spread,
                             shortest: Number,
                             toneCount: Int,
                             at attack: Number) -> Number {
        switch spread {
        case let .perTone(seconds):
            clock.length(seconds.duration.numberValue, attack)

        case let .total(share):
            share.numberValue * shortest / Number(toneCount - 1)
        }
    }

    //
    // How far apart the tones of a roll with a sign start; `nil` if they aren't one.
    //
    internal func rollSpread(of tones: [Int]) -> Number? {
        guard tones.count > 1,
              let first = _firstTone(of: tones),
              let arpeggio = sources[first].ornamentation?.arpeggio
        else { return nil }

        return _spread(tones,
                       of: arpeggio,
                       rules: rules[sources[first].part].arpeggio,
                       at: sources[first].attack)
    }

    // MARK: Private Instance Methods

    //
    // The tone whose arpeggio a roll follows: first strand, then lowest pitch.
    //
    private func _firstTone(of tones: [Int]) -> Int? {
        tones.min { (sources[$0].strand, sources[$0].startPitch) < (sources[$1].strand, sources[$1].startPitch) }
    }

    private mutating func _roll(_ tones: [Int],
                                at attack: Number) {
        guard let first = _firstTone(of: tones),
              let arpeggio = sources[first].ornamentation?.arpeggio
        else { return }

        let arpeggioRules = rules[sources[first].part].arpeggio
        let direction = arpeggio.direction ?? arpeggioRules?.direction ?? RenderingDefaults.arpeggioDirection
        let anchor = arpeggio.execution?.anchor ?? arpeggioRules?.anchor ?? RenderingDefaults.arpeggioAnchor
        let perTone = _spread(tones,
                              of: arpeggio,
                              rules: arpeggioRules,
                              at: attack)
        var ordered = tones.sorted { (sources[$0].startPitch, sources[$0].strand) < (sources[$1].startPitch, sources[$1].strand) }

        if direction == .down {
            ordered.reverse()
        }

        let count = ordered.count

        for (position, tone) in ordered.enumerated() {
            let steps = anchor == .firstOnBeat ? Number(position) : -Number(count - 1 - position)

            starts[tone] += steps * perTone
        }

        guard anchor == .lastOnBeat,
              let rollStart = ordered.map({ starts[$0] }).min()
        else { return }

        //
        // Every tone of a roll is in one part (see `rollArpeggios`).
        //
        for predecessor in releases[Moment(part: sources[first].part, time: attack)] ?? [] {
            ends[predecessor] = min(ends[predecessor], rollStart)
        }
    }

    //
    // How far apart a roll's tones start: its execution's spread, else the rules', else the
    // default.  A total spread is shared among the gaps between tones.
    //
    private func _spread(_ tones: [Int],
                         of arpeggio: NoteTable<TimeType, PitchType>.Arpeggio,
                         rules: ArpeggioRules?,
                         at attack: Number) -> Number {
        let shortest = tones.map { sources[$0].duration }.min() ?? 0
        let gaps = Number(tones.count - 1)

        switch arpeggio.execution?.spread {
        case let .perTone(length):
            return TimeType.number(of: length.duration)

        case let .total(share):
            return share.numberValue * shortest / gaps

        case nil:
            break
        }

        guard let spread = rules?.spread
        else {
            return defaultRollSpread(shortest: shortest,
                                     toneCount: tones.count,
                                     at: attack)
        }

        return rollSpread(spread,
                          shortest: shortest,
                          toneCount: tones.count,
                          at: attack)
    }
}

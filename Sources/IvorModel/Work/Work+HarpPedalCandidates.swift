// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorInstrument
internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Internal Instance Methods

    //
    // The written times a harp pedal change in `part` may fall at: the attacks and releases of its
    // notes, and `extraTimes`, each with where it lands in the rendered work, in seconds, in time
    // order. Also returns the probe's traced rendering and its clock, which hear the part as the
    // work itself does, since pedal entries change nothing that sounds.
    //
    // Each time's place comes from a probe: the part, given an entry at every time (each unlike
    // the one before, so none folds), is rendered, and each entry, which keeps its ID, says where
    // its time went: after the lead-in and any fermata holds. A note's own attack can't say it,
    // since a grace note before the beat moves its rendered note's attack, not the beat.
    //
    internal func harpPedalProbe<TimeType: RenderableTime>(_ part: Part<TimeType, Pitch>,
                                                           extraTimes: [TimeType] = [],
                                                           seconds: (Work) -> (TimeType) -> Number) throws(Error) -> HarpPedalCandidates<TimeType> {
        var times: [Number: TimeType] = [:]

        for strand in part.strands {
            for note in strand.noteTable {
                times[note.attack.number] = note.attack
                times[note.release.number] = note.release
            }
        }

        for time in extraTimes {
            times[time.number] = time
        }

        var probe = HarpPedalTable<TimeType>()
        var probeIDs: [EntryID: TimeType] = [:]
        var alternate = HarpPedals.allNatural

        for (index, time) in times.values.sorted().enumerated() {
            alternate[letter: .d] = index.isMultiple(of: 2) ? .natural : .flat
            probeIDs[probe.insert(time: time, pedals: alternate).entryID] = time
        }

        var probed = self

        _ = try probed.modifyPart(part.partID, as: Part<TimeType, Pitch>.self) { $0.harpPedals = probe }

        let traced = try probed.tracedRendering()
        let clock = seconds(traced.rendering.work)
        var candidates: [(time: TimeType, seconds: Number)] = []

        if let rendered = traced.rendering.work.part(part.partID, as: Part<TimeType, Pitch>.self) {
            for entry in rendered.harpPedals {
                if let time = probeIDs[entry.entryID] {
                    candidates.append((time, clock(entry.time)))
                }
            }
        }

        return HarpPedalCandidates(candidates: candidates.sorted { $0.time < $1.time },
                                   clock: clock,
                                   traced: traced)
    }
}

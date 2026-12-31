// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import XestiNumbers

//
// What a standard work sounds like: every rendered note's span and pitches, and the tempo map the
// holds leave, whatever moved the work to make room at its start.
//
struct OrnamentSound {
    struct Note {
        let end: Number
        let endPitch: Pitch
        let part: Int
        let start: Number
        let startPitch: Pitch
    }

    let notes: [Note]
    let tempos: [Number]

    init(_ work: Work,
         options: RenderingOptions = RenderingOptions()) throws {
        let rendered = try work.rendered(options: options).work
        var notes: [Note] = []

        for (index, partID) in rendered.partIDs.enumerated() {
            if let part = rendered.part(partID, as: Part<ScoreTime, Pitch>.self) {
                notes += part.strands.flatMap(\.noteTable).map {
                    Note(end: $0.release.numberValue, endPitch: $0.endPitch, part: index, start: $0.attack.numberValue, startPitch: $0.startPitch)
                }
            } else if let part = rendered.part(partID, as: Part<WallTime, Pitch>.self) {
                notes += part.strands.flatMap(\.noteTable).map {
                    Note(end: $0.release.numberValue, endPitch: $0.endPitch, part: index, start: $0.attack.numberValue, startPitch: $0.startPitch)
                }
            }
        }

        self.notes = notes.sorted {
            ($0.part, $0.start, $0.end, $0.startPitch, $0.endPitch) < ($1.part, $1.start, $1.end, $1.startPitch, $1.endPitch)
        }
        self.tempos = (rendered.tempoMap ?? TempoMap()).flatMap { [$0.scoreTime.numberValue, $0.tempo.numberValue] }
    }
}

// MARK: -

extension OrnamentSound {

    //
    // The first notes that only one of the two has, in brief; empty if they sound the same.
    //
    func difference(from other: Self) -> String {
        guard self != other
        else { return "" }

        let missing = other.notes.filter { !notes.contains($0) }
        let added = notes.filter { !other.notes.contains($0) }

        return "missing \(missing.prefix(3).map(\.brief)), added \(added.prefix(3).map(\.brief)), \(notes.count) notes for \(other.notes.count)"
            + (tempos == other.tempos ? "" : ", other tempos")
    }
}

// MARK: -

extension OrnamentSound.Note {
    var brief: String {
        "\(part): \(start.doubleValue)-\(end.doubleValue) \(startPitch.plain)"
    }
}

// MARK: - Equatable

extension OrnamentSound: Equatable {
}

// MARK: - Equatable

extension OrnamentSound.Note: Equatable {
}

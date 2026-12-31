// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

typealias ScoreNotes = NoteTable<ScoreTime, Pitch>

typealias StandardScoreOptions = Template.GenerationOptions<ScoreTime, Pitch>

typealias StandardScoreState = Template.State<ScoreTime, Pitch>

struct BeginCountVisitor: Template.ContentVisitor {
    let role: Template.ChainRole

    func visit<TimeType>(_ model: Template.Model<TimeType, some Any>) -> UInt? where TimeType.DurationType: TemplateDuration {
        guard let chain = model.chains.chain(for: role)
        else { return nil }

        var count: UInt = 0

        chain.forEach { transition in
            if case .begin = transition.source {
                count += transition.weight
            }
        }

        return count
    }
}

//
// Records one more derivation in whatever model it's given, or throws `error` instead.
//
struct DerivationAdder: Template.ModelTransformer {
    let error: Template.Error?

    init(error: Template.Error? = nil) {
        self.error = error
    }

    func transform<T, P>(_ model: Template.Model<T, P>) throws(Template.Error) -> Template.Model<T, P> where T.DurationType: TemplateDuration {
        if let error {
            throw error
        }

        return Template.Model(chains: model.chains,
                              vocabulary: model.vocabulary,
                              derivations: model.derivations + [.init(kind: .pruned(minimumCount: 2, lowestOrder: 2),
                                                                      transitionCount: 0,
                                                                      sourceCount: 1)])
    }
}

struct DerivationCountVisitor: Template.ContentVisitor {
    func visit<TimeType>(_ model: Template.Model<TimeType, some Any>) -> Int where TimeType.DurationType: TemplateDuration {
        model.derivations.count
    }
}

//
// Where a grid case’s time should fall: its bar, beat, offset and beat length.
//
struct ExpectedPosition {
    let bar: Int
    let beat: Int?
    let offset: Number
    let beatLength: Number?

    init(_ bar: Int,
         _ beat: Int?,
         _ offset: Number,
         _ beatLength: Number?) {
        self.bar = bar
        self.beat = beat
        self.offset = offset
        self.beatLength = beatLength
    }
}

struct GridCase {
    let entries: [(Number, String)]
    let pickup: Number
    let time: Number
    let expected: ExpectedPosition?
}

struct GridTable {
    let entries: [(Number, String)]
    let pickup: Number
}

struct MaximumOrderVisitor: Template.ContentVisitor {
    func visit<TimeType>(_ model: Template.Model<TimeType, some Any>) -> Int where TimeType.DurationType: TemplateDuration {
        model.chains.maximumOrder
    }
}

//
// A note’s attack, duration and start pitch, compared by value (so 2 and 2.0
// are equal) and ignoring its note ID.
//
struct NoteTripleSB {
    let attack: ScoreTime
    let duration: ScoreDuration
    let pitch: Pitch
}

//
// A pedaled harp part's table, with the work it's in.
//
struct PedaledTable {
    let harpPedals: HarpPedalTable<ScoreTime>
    let work: Work

    var count: Int {
        harpPedals.count
    }

    var first: HarpPedalTable<ScoreTime>.Entry? {
        harpPedals.first
    }
}

//
// Records what it's handed: the names of the time and pitch types, the parts' IDs and the clock; or
// throws `error` instead.
//
struct RenderableContentRecorder: Work.RenderableContentVisitor {
    typealias Result = (typeNames: String, partIDs: [PartID], clock: RenderingClock)

    let error: Work.Error?

    init(error: Work.Error? = nil) {
        self.error = error
    }

    func visit<TimeType: RenderableTime,
               PitchType: RenderablePitch>(_ parts: [Part<TimeType, PitchType>],
                                           clock: RenderingClock) throws(Work.Error) -> Result {
        if let error {
            throw error
        }

        return ("\(TimeType.self) \(PitchType.self)", parts.map(\.partID), clock)
    }
}

// A rendered note: start and length in whole notes (or seconds), and pitches.
struct RenderedNote {
    let start: Number
    let length: Number
    let pitch: Pitch
    let endPitch: Pitch

    init(_ start: Number,
         _ length: Number,
         _ pitch: Pitch,
         _ endPitch: Pitch? = nil) {
        self.start = start
        self.length = length
        self.pitch = pitch
        self.endPitch = endPitch ?? pitch
    }
}

//
// One half of a slur: without a slur ID, or with one.
//
enum SlurHalf {
    case bare
    case id(String)

    var values: [Extra.AssociatedValue] {
        switch self {
        case .bare:
            []

        case let .id(slurID):
            [.string(slurID)]
        }
    }
}

struct TypeNameVisitor: Template.ContentVisitor {
    func visit<TimeType, PitchType>(_ model: Template.Model<TimeType, PitchType>) -> String where TimeType.DurationType: TemplateDuration {
        "\(TimeType.self) \(PitchType.self)"
    }
}

// One written note of a rendering test: attack, duration, pitch(es) and ornamentation.
struct WrittenNote {
    let attack: Number
    let duration: Number
    let pitch: Pitch
    let endPitch: Pitch?
    let extras: Extras?
    let ornamentation: ScoreNotes.Ornamentation?

    init(_ attack: Number,
         _ duration: Number,
         _ pitch: Pitch,
         endPitch: Pitch? = nil,
         extras: Extras? = nil,
         _ ornamentation: ScoreNotes.Ornamentation? = nil) {
        self.attack = attack
        self.duration = duration
        self.pitch = pitch
        self.endPitch = endPitch
        self.extras = extras
        self.ornamentation = ornamentation
    }
}

// MARK: - CustomStringConvertible

extension RenderedNote: CustomStringConvertible {
    var description: String {
        "(\(start), \(length), \(pitch)\(endPitch == pitch ? "" : "→\(endPitch)"))"
    }
}

// MARK: - CustomTestStringConvertible

extension GridCase: CustomTestStringConvertible {
    var testDescription: String {
        "\(entries.map { "\($1)@\($0)" }.joined(separator: ", ")) pickup \(pickup) at \(time)"
    }
}

// MARK: - CustomTestStringConvertible

extension GridTable: CustomTestStringConvertible {
    var testDescription: String {
        "\(entries.map { "\($1)@\($0)" }.joined(separator: ", ")) pickup \(pickup)"
    }
}

// MARK: - Equatable

extension NoteTripleSB: Equatable {
}

// MARK: - Equatable

extension RenderedNote: Equatable {
}

// MARK: - Sequence

extension PedaledTable: Sequence {
    func makeIterator() -> HarpPedalTable<ScoreTime>.Iterator {
        harpPedals.makeIterator()
    }
}

// MARK: - Sendable

extension ExpectedPosition: Sendable {
}

// MARK: - Sendable

extension GridCase: Sendable {
}

// MARK: - Sendable

extension GridTable: Sendable {
}

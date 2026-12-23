// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

//
// The part is `makeTwoHandPiano()`: a right hand (E4 at 0, G4 at 1) and a left hand (C3 at 1,
// two beats long) with its own dynamic map (p at 1).
//
struct PartScopedTransformTests {
}

// MARK: -

extension PartScopedTransformTests {
    @Test
    func augment_defaultAnchorIsTheChosenNotesStart() throws {
        var part = makeTwoHandPiano()
        let leftHand = part.strandIDs[1]

        try part.augment(by: 2,
                         anchor: nil,
                         selection: .strands([leftHand: .whole]),
                         applyTo: .all,
                         alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
        #expect(part.strands[1].noteTable.first?.attack == scoreTime(1))
        #expect(part.strands[1].noteTable.first?.duration == scoreDuration(4))
    }

    @Test
    func augment_whole_scalesEveryStrand() throws {
        var part = makeTwoHandPiano()

        try part.augment(by: 2, anchor: nil, selection: .whole, applyTo: .all, alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 2].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [scoreTime(2)])
        #expect(part.strands[1].dynamicMap?.map(\.time) == [scoreTime(2)])
    }

    @Test
    func diminish_whole_scalesEveryStrand() throws {
        var part = makeTwoHandPiano()

        try part.diminish(by: 2, anchor: nil, selection: .whole, applyTo: .all, alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, frac(1, 2)].map(scoreTime))
        #expect(part.strands[1].noteTable.first?.duration == scoreDuration(1))
        #expect(part.strands[1].dynamicMap?.map(\.time) == [scoreTime(frac(1, 2))])
    }

    @Test
    func invert_oneStrand_leavesTheOther() throws {
        var part = makeTwoHandPiano()
        let rightHand = part.strandIDs[0]

        try part.invert(around: Pitch.e4...Pitch.g4, selection: .strands([rightHand: .whole]))

        #expect(part.strands[0].noteTable.map(\.startPitch) == [.g4, .e4])
        #expect(part.strands[1].noteTable.map(\.startPitch) == [.c3])
    }

    @Test
    func move_oneStrand_carriesOnlyItsOwnMap() throws {
        var part = makeTwoHandPiano()
        let leftHand = part.strandIDs[1]

        try part.move(by: later(1),
                      selection: .strands([leftHand: .whole]),
                      applyTo: .all,
                      alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [scoreTime(2)])
        #expect(part.strands[1].dynamicMap?.map(\.time) == [scoreTime(2)])
    }

    @Test
    func move_someNotes_leavesTheRestOfTheStrand() throws {
        var part = makeTwoHandPiano()
        let rightHand = part.strandIDs[0]
        let g4 = try #require(part.strands[0].noteTable.last?.noteID)

        try part.move(by: later(2),
                      selection: .strands([rightHand: .notes([g4])]),
                      applyTo: .all,
                      alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 3].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [scoreTime(1)])
    }

    @Test
    func quantize_whole_snapsEveryStrand() throws {
        var part = makeTwoHandPiano()
        let quantizer = try ScoreQuantizer(factors: [1])

        try part.move(by: later(frac(1, 3)), selection: .whole, applyTo: .all, alsoCarry: [])

        part.quantize(using: quantizer, selection: .whole, applyTo: .all, alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [scoreTime(1)])
    }

    @Test
    func reverse_oneStrand_mirrorsWithinItsOwnExtent() throws {
        var part = makeTwoHandPiano()
        let rightHand = part.strandIDs[0]

        try part.reverse(within: nil,
                         selection: .strands([rightHand: .whole]),
                         applyTo: .all,
                         alsoCarry: [])

        #expect(part.strands[0].noteTable.map(\.startPitch) == [.g4, .e4])
        #expect(part.strands[0].noteTable.map(\.attack) == [0, 1].map(scoreTime))
        #expect(part.strands[1].noteTable.map(\.attack) == [scoreTime(1)])
    }

    @Test
    func transpose_oneStrand_leavesTheOther() throws {
        var part = makeTwoHandPiano()
        let rightHand = part.strandIDs[0]

        try part.transpose(by: DirectedInterval(interval: .perfect8, direction: .ascending),
                           selection: .strands([rightHand: .whole]))

        #expect(part.strands[0].noteTable.map(\.startPitch) == [.e5, .g5])
        #expect(part.strands[1].noteTable.map(\.startPitch) == [.c3])
    }
}

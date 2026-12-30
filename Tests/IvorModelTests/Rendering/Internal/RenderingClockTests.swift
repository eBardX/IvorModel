// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

struct RenderingClockTests {
}

// MARK: -

extension RenderingClockTests {
    @Test
    func initScore_defaultGracePerNoteIsASixtyFourth() {
        #expect(scoreRenderingClock().defaultGracePerNote == frac(1, 64))
    }

    @Test
    func initScore_eighth() {
        #expect(scoreRenderingClock().eighth == frac(1, 8))
    }

    @Test
    func initScore_isCompound() throws {
        let clock = try scoreRenderingClock(meterTable: makeMeterTable([(0, "6/8"), (1, "3/8"), (2, "3/4"), (3, "12/8")]))

        #expect(clock.isCompound(frac(1, 2)))
        #expect(!clock.isCompound(frac(3, 2)))
        #expect(!clock.isCompound(frac(5, 2)))
        #expect(clock.isCompound(4))
        #expect(clock.isCompound(-1))
    }

    @Test
    func initScore_isCompound_goesByTheSignature() throws {
        var table = try makeMeterTable([(1, "6/8+3/8")])

        try table.insert(scoreTime: 0,
                         meter: meter("6/8"),
                         customPulse: Array(repeating: scoreDuration(frac(1, 8)), count: 6))

        let clock = scoreRenderingClock(meterTable: table)

        #expect(clock.isCompound(0))
        #expect(!clock.isCompound(1))
    }

    @Test
    func initScore_isCompoundWithNoMeter() {
        #expect(!scoreRenderingClock().isCompound(0))
    }

    @Test
    func initScore_key() throws {
        let clock = try scoreRenderingClock(keyTable: makeKeyTable([(1, -1)]))

        #expect(clock.key(2) == key(-1))
        #expect(clock.key(-1) == clock.key(0))
    }

    @Test
    func initScore_length() {
        //
        // At ♩ = 60 a second is a quarter note.
        //
        #expect(isClose(scoreRenderingClock().length(1, 0), frac(1, 4)))
        #expect(isClose(scoreRenderingClock().length(2, 3), frac(1, 2)))
    }

    @Test
    func initScore_seconds() {
        #expect(isClose(scoreRenderingClock().seconds(0, frac(1, 2)), 2))
        #expect(isClose(scoreRenderingClock().seconds(-frac(1, 4), 0), 0))
    }

    @Test
    func initScore_subdivision() throws {
        #expect(try scoreRenderingClock().subdivision(#require(TremoloStrokes(uintValue: 2))) == frac(1, 16))
        #expect(try scoreRenderingClock().subdivision(#require(TremoloStrokes(uintValue: 1))) == frac(1, 8))
    }

    @Test
    func initWall_hasNoMeterOrSubdivision() throws {
        let clock = RenderingClock(keyTable: KeyTable())

        #expect(clock.eighth == nil)
        #expect(!clock.isCompound(0))
        #expect(clock.key(0) == nil)
        #expect(try clock.subdivision(#require(TremoloStrokes(uintValue: 2))) == nil)
    }

    @Test
    func initWall_keyFollowsTheKeyTableInSeconds() throws {
        let clock = try RenderingClock(keyTable: makeWallKeyTable([(1_000, 2), (3_000, -3)]))

        #expect(clock.key(frac(1, 2)) == nil)
        #expect(clock.key(1) == key(2))
        #expect(clock.key(frac(5, 2)) == key(2))
        #expect(clock.key(3) == key(-3))
        #expect(clock.key(-1) == nil)
    }

    @Test
    func initWall_lengthsAreSeconds() {
        let clock = RenderingClock(keyTable: KeyTable())

        #expect(clock.defaultGracePerNote == frac(1, 25))
        #expect(clock.length(frac(3, 2), 7) == frac(3, 2))
        #expect(clock.seconds(1, frac(5, 2)) == frac(3, 2))
    }
}

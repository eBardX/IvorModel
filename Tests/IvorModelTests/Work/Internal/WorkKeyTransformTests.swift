// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkKeyTransformTests {
}

// MARK: -

extension WorkKeyTransformTests {
    @Test
    func keyTransform_mutatesTableInPlace() throws {
        let transform: Work.KeyTransform<ScoreTime> = { keyTable in
            keyTable.removeAll()
        }
        var keyTable = try makeKeyTable([(0, 2)])

        try transform(&keyTable)

        #expect(keyTable.isEmpty)
    }

    @Test
    func keyTransform_throwsKeyTableError() throws {
        let transform: Work.KeyTransform<WallTime> = { keyTable in
            try keyTable.diminish(by: 0)
        }
        var keyTable = try makeWallKeyTable([(1_000, 2)])

        #expect(throws: KeyTable<WallTime>.Error.invalidDiminutionFactor(0)) {
            try transform(&keyTable)
        }
    }
}

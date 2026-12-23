// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers

struct WorkContentCasesTests {
}

// MARK: -

extension WorkContentCasesTests {
    @Test
    func cases_scoreCarriesItsTables() throws {
        let meterTable = try makeMeterTable([(0, "3/4")])
        let keyTable = try makeKeyTable([(0, 2)])
        let content = Work.Content.absoluteScore([], TempoMap(), meterTable, keyTable)

        guard case let .absoluteScore(parts, _, meters, keys) = content.cases
        else { Issue.record("Expected absolute score content"); return }

        #expect(parts.isEmpty)
        #expect(meters == meterTable)
        #expect(keys == keyTable)
    }

    @Test
    func cases_keepTheParts() {
        let part = Part<WallTime, NoteNumber>(name: "Organ")
        let content = Work.Content.keyboardWall([part], KeyTable())

        guard case let .keyboardWall(parts, _) = content.cases
        else { Issue.record("Expected keyboard wall content"); return }

        #expect(parts.map(\.partID) == [part.partID])
    }

    @Test
    func cases_matchTheFactories() {
        let checks: [(Work.Content, String)] = [(.absoluteScore([], TempoMap(), MeterTable(), KeyTable()), "absoluteScore"),
                                                (.absoluteWall([], KeyTable()), "absoluteWall"),
                                                (.keyboardScore([], TempoMap(), MeterTable(), KeyTable()), "keyboardScore"),
                                                (.keyboardWall([], KeyTable()), "keyboardWall"),
                                                (.standardScore([], TempoMap(), MeterTable(), KeyTable()), "standardScore"),
                                                (.standardWall([], KeyTable()), "standardWall")]

        for (content, name) in checks {
            #expect(caseName(content.cases) == name)
        }
    }
}

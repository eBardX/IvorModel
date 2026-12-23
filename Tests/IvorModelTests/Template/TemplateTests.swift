// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
@testable import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers

struct TemplateTests {
}

// MARK: -

extension TemplateTests {
    @Test
    func accept() throws {
        let absoluteScore = try #require(MarkovChain<Template.State<ScoreTime, Frequency>>())
        let absoluteWall = try #require(MarkovChain<Template.State<WallTime, Frequency>>())
        let keyboardScore = try #require(MarkovChain<Template.State<ScoreTime, NoteNumber>>())
        let keyboardWall = try #require(MarkovChain<Template.State<WallTime, NoteNumber>>())
        let standardScore = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let standardWall = try #require(MarkovChain<Template.State<WallTime, Pitch>>())
        let visitor = TypeNameVisitor()

        #expect(Template(name: "T", content: .absoluteScore(Template.Model(chains: .joint(absoluteScore)))).accept(visitor) == "ScoreTime Frequency")
        #expect(Template(name: "T", content: .absoluteWall(Template.Model(chains: .joint(absoluteWall)))).accept(visitor) == "WallTime Frequency")
        #expect(Template(name: "T", content: .keyboardScore(Template.Model(chains: .joint(keyboardScore)))).accept(visitor) == "ScoreTime NoteNumber")
        #expect(Template(name: "T", content: .keyboardWall(Template.Model(chains: .joint(keyboardWall)))).accept(visitor) == "WallTime NoteNumber")
        #expect(Template(name: "T", content: .standardScore(Template.Model(chains: .joint(standardScore)))).accept(visitor) == "ScoreTime Pitch")
        #expect(Template(name: "T", content: .standardWall(Template.Model(chains: .joint(standardWall)))).accept(visitor) == "WallTime Pitch")
    }

    @Test
    func accept_passesMarkovChain() throws {
        let markovChain = try #require(MarkovChain<Template.State<WallTime, NoteNumber>>(maximumOrder: 3))
        let tmpl = Template(name: "T", content: .keyboardWall(Template.Model(chains: .joint(markovChain))))

        #expect(tmpl.accept(MaximumOrderVisitor()) == 3)
    }

    @Test
    func codable_normalizesName() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let data = try JSONEncoder().encode(Template(name: "T", content: .standardScore(Template.Model(chains: .joint(markovChain)))))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["name"] = "  My \n Template "

        let decoded = try JSONDecoder().decode(Template.self,
                                               from: JSONSerialization.data(withJSONObject: object))

        #expect(decoded.name == "My Template")
    }

    @Test
    func codable_oldVersion_throwsUnsupportedVersion() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let data = try JSONEncoder().encode(Template(name: "T", content: .standardScore(Template.Model(chains: .joint(markovChain)))))
        var object = try #require(JSONSerialization.jsonObject(with: data) as? [String: Any])

        object["version"] = 3
        object["analysisOptions"] = nil

        #expect(throws: Template.Error.unsupportedVersion(3)) {
            try JSONDecoder().decode(Template.self,
                                     from: JSONSerialization.data(withJSONObject: object))
        }
    }

    @Test
    func comparable() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let alpha  = Template(name: "Alpha", content: .standardScore(Template.Model(chains: .joint(markovChain))))
        let beta   = Template(name: "Beta", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        #expect(alpha < beta)
        #expect(!(beta < alpha))
    }

    @Test
    func currentVersion() {
        #expect(Template.currentVersion == 1)
    }

    @Test
    func equality() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        #expect(tmpl == tmpl) // swiftlint:disable:this identical_operands
    }

    @Test
    func inequality() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl1  = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(markovChain))))
        let tmpl2  = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        #expect(tmpl1 != tmpl2)
    }

    @Test
    func init_normalizesName() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())

        #expect(Template(name: " My\t Template ", content: .standardScore(Template.Model(chains: .joint(markovChain)))).name == "My Template")
    }

    @Test
    func init_properties() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Fugue", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        #expect(tmpl.name == "Fugue")
        #expect(tmpl.version == Template.currentVersion)
    }

    @Test
    func isLocked_default() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Fugue", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        #expect(!tmpl.isLocked)
    }

    @Test
    func maximumOrder() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

        #expect(tmpl.maximumOrder >= 0)
    }

    @Test
    func metrics_empty() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>(maximumOrder: 2))
        let metrics = try #require(Template(name: "T", content: .standardScore(Template.Model(chains: .joint(markovChain)))).metrics(for: .joint))

        #expect(metrics.order == 2)
        #expect(metrics.recommendedOrder == nil)
        #expect(metrics.stateCount == 0)
        #expect(metrics.transitionCount == 0)
        #expect(metrics.branchingRatio == 0)
    }

    @Test
    func metrics_trained() throws {
        var table = NoteTable<ScoreTime, Pitch>()

        table.insert(attack: 0, duration: 1, pitch: .c4)
        table.insert(attack: 1, duration: 1, pitch: .e4)
        table.insert(attack: 2, duration: 1, pitch: .c4)
        table.insert(attack: 3, duration: 2, pitch: .g4)

        let work = Work(name: "W", content: .standardScore([Part(name: "Piano", noteTable: table)], TempoMap(), MeterTable(), KeyTable()))
        let tmpl = try Template.analyzeNoteEvents(in: work, scope: .all, maximumOrder: 1, name: "Test")

        guard case let .standardScore(model) = tmpl.content
        else { Issue.record("Unexpected content"); return }

        let expected = try #require(model.chains.chain(for: .joint)).metrics()
        let metrics = try #require(tmpl.metrics(for: .joint))

        #expect(metrics.order == 1)
        #expect(metrics.recommendedOrder == expected.recommendedOrder)
        #expect(metrics.stateCount == expected.distinctStates)
        #expect(metrics.stateCount == 3)
        #expect(metrics.transitionCount == expected.orderMetrics[1].totalTransitions)
        #expect(metrics.transitionCount > 0)
        #expect(metrics.branchingRatio == expected.orderMetrics[1].branchingRatio)
        #expect(metrics.branchingRatio > 0)
    }

    @Test
    func pitchNotation_absolute() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Frequency>>())
        let tmpl = Template(name: "Test", content: .absoluteScore(Template.Model(chains: .joint(mc))))

        #expect(tmpl.pitchNotation == .absolute)
    }

    @Test
    func pitchNotation_keyboard() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, NoteNumber>>())
        let tmpl = Template(name: "Test", content: .keyboardScore(Template.Model(chains: .joint(mc))))

        #expect(tmpl.pitchNotation == .keyboard)
    }

    @Test
    func pitchNotation_standard() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

        #expect(tmpl.pitchNotation == .standard)
    }

    @Test
    func rename() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        var tmpl = Template(name: "Original", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        try tmpl.rename(to: "Renamed")

        #expect(tmpl.name == "Renamed")
    }

    @Test
    func rename_locked_throws() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        var tmpl = Template(name: "Original", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        tmpl.isLocked = true

        #expect(throws: Template.Error.templateIsLocked) {
            try tmpl.rename(to: "Renamed")
        }
        #expect(tmpl.name == "Original")
    }

    @Test
    func rename_normalizesName() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        var tmpl = Template(name: "Original", content: .standardScore(Template.Model(chains: .joint(markovChain))))

        try tmpl.rename(to: "  Re  named ")

        #expect(tmpl.name == "Re named")
    }

    @Test
    func timeBasis_score() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardScore(Template.Model(chains: .joint(mc))))

        #expect(tmpl.timeBasis == .score)
    }

    @Test
    func timeBasis_wall() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, Pitch>>())
        let tmpl = Template(name: "Test", content: .standardWall(Template.Model(chains: .joint(mc))))

        #expect(tmpl.timeBasis == .wall)
    }
}

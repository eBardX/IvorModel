// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
@testable import IvorTuning
import Testing
import XestiMarkov

struct TemplateContentTests {
}

// MARK: -

extension TemplateContentTests {
    @Test
    func codable_absoluteScore() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Frequency>>())
        let original: Template.Content = .absoluteScore(Template.Model(chains: .joint(mc)))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == .absolute)
        #expect(decoded.timeBasis == .score)
    }

    @Test
    func codable_score() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let original: Template.Content = .standardScore(Template.Model(chains: .joint(mc)))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == original.pitchNotation)
        #expect(decoded.timeBasis == original.timeBasis)
    }

    @Test
    func codable_keyboardWall() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, NoteNumber>>())
        let original: Template.Content = .keyboardWall(Template.Model(chains: .joint(mc)))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == .keyboard)
        #expect(decoded.timeBasis == .wall)
    }

    @Test
    func codable_wall() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, Pitch>>())
        let original: Template.Content = .standardWall(Template.Model(chains: .joint(mc)))
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Content.self,
                                               from: data)

        #expect(decoded.pitchNotation == original.pitchNotation)
        #expect(decoded.timeBasis == original.timeBasis)
    }

    @Test
    func pitchNotation_absolute() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, Frequency>>())
        let content: Template.Content = .absoluteWall(Template.Model(chains: .joint(mc)))

        #expect(content.pitchNotation == .absolute)
    }

    @Test
    func pitchNotation_keyboard() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, NoteNumber>>())
        let content: Template.Content = .keyboardWall(Template.Model(chains: .joint(mc)))

        #expect(content.pitchNotation == .keyboard)
    }

    @Test
    func pitchNotation_standard() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, Pitch>>())
        let content: Template.Content = .standardWall(Template.Model(chains: .joint(mc)))

        #expect(content.pitchNotation == .standard)
    }

    @Test
    func timeBasis_score() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let content: Template.Content = .standardScore(Template.Model(chains: .joint(mc)))

        #expect(content.timeBasis == .score)
    }

    @Test
    func timeBasis_wall() throws {
        let mc = try #require(MarkovChain<Template.State<WallTime, Pitch>>())
        let content: Template.Content = .standardWall(Template.Model(chains: .joint(mc)))

        #expect(content.timeBasis == .wall)
    }
}

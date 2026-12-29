// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov

struct TemplateModelChainsDerivedTests {
}

// MARK: -

extension TemplateModelChainsDerivedTests {
    @Test
    func mapped_joint_passesItsRole() throws {
        let chains = try standardScoreModel(of: analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4]))).chains
        var roles: [Template.ChainRole] = []
        let result = chains.mapped { role, markovChain in
            roles.append(role)

            return markovChain.filtered { $0.source.order == 0 }
        }

        #expect(roles == [.joint])
        #expect(result.roles == [.joint])
        #expect(result.transitionCount == 3)
    }

    @Test
    func mapped_separate_replacesEachChainByRole() throws {
        let work = makeMelodyWork([.c4, .e4, .g4])
        let chains = try standardScoreModel(of: analyzeAddingTemplate(work, states: .init(separatesPitchAndDuration: true))).chains
        let result = chains.mapped { role, markovChain in
            role == .pitch ? markovChain.filtered { _ in false } : markovChain
        }

        #expect(result.roles == [.duration, .pitch])
        #expect(result.chain(for: .duration)?.transitionCount == chains.chain(for: .duration)?.transitionCount)
        #expect(result.chain(for: .pitch)?.transitionCount == 0)
    }

    @Test
    func transitionCount_addsUpEveryChain() throws {
        for separates in [false, true] {
            let template = try analyzeAddingTemplate(makeMelodyWork([.c4, .e4, .g4]),
                                                     states: .init(separatesPitchAndDuration: separates))
            let expected = try template.chainRoles.reduce(0) { try $0 + transitions(of: template, $1).count }

            #expect(expected > 0)
            #expect(try standardScoreModel(of: template).chains.transitionCount == expected)
        }
    }
}

// © 2026 John Gary Pusey (see LICENSE.md)

import Foundation
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiMarkov
import XestiNumbers
import XestiTools

struct TemplateSourceTests {
}

// MARK: -

extension TemplateSourceTests {
    @Test
    func codable() throws {
        let original = Template.Source(workID: WorkID(),
                                       workName: "Work",
                                       partID: PartID(),
                                       partName: "Part",
                                       partStrandCount: 2,
                                       strands: [Template.SourceStrand(strandID: StrandID(), name: "RH")],
                                       isNoteSelection: true)
        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(Template.Source.self,
                                               from: data)

        #expect(decoded == original)
    }

    @Test
    func hashable() {
        let workID = WorkID()
        let partID = PartID()
        let sources: Set = [Template.Source(workID: workID,
                                            workName: "W",
                                            partID: partID,
                                            partName: "P",
                                            partStrandCount: 1,
                                            strands: [],
                                            isNoteSelection: false),
                            Template.Source(workID: workID,
                                            workName: "W",
                                            partID: partID,
                                            partName: "P",
                                            partStrandCount: 1,
                                            strands: [],
                                            isNoteSelection: false),
                            Template.Source(workID: workID,
                                            workName: "W",
                                            partID: PartID(),
                                            partName: "P",
                                            partStrandCount: 1,
                                            strands: [],
                                            isNoteSelection: false)]

        #expect(sources.count == 2)
    }

    @Test
    func init_storesValues() {
        let workID = WorkID()
        let partID = PartID()
        let source = Template.Source(workID: workID,
                                     workName: "Work",
                                     partID: partID,
                                     partName: "Part",
                                     partStrandCount: 3,
                                     strands: [],
                                     isNoteSelection: false)

        #expect(source.partID == partID)
        #expect(source.partName == "Part")
        #expect(source.partStrandCount == 3)
        #expect(source.workID == workID)
        #expect(source.workName == "Work")
    }

    @Test
    func initWorkSource_missingPart_isNil() {
        let work = makeStandardScoreWork(Fixtures.threeNoteMelody)

        #expect(Template.Source(work: work, source: Template.SourceScope(partID: PartID(), selection: .whole)) == nil)
    }

    @Test
    func initWorkSource_someStrands() throws {
        let work = TemplateSourceFixture.work()
        let (rightHand, _) = TemplateSourceFixture.hands(work)
        let scope = try #require(Template.SourceScope.resolve(Work.Scope(strands: [rightHand]), in: work).first)
        let source = try #require(Template.Source(work: work, source: scope))

        #expect(source.partStrandCount == 2)
        #expect(source.strands.map(\.strandID) == [rightHand])
        #expect(!source.hasEveryStrand)
    }

    @Test
    func initWorkSource_wholePart() throws {
        let work = makeNamedStandardScoreWork("Tune", Fixtures.threeNoteMelody)
        let partID = work.partIDs[0]
        let source = try #require(Template.Source(work: work, source: Template.SourceScope(partID: partID, selection: .whole)))
        let strandID = try #require(work.part(partID, as: Part<ScoreTime, Pitch>.self)?.strandIDs.first)

        #expect(source.partID == partID)
        #expect(source.partName == "Piano")
        #expect(source.partStrandCount == 1)
        #expect(source.strands == [Template.SourceStrand(strandID: strandID, name: "")])
        #expect(source.hasEveryStrand)
        #expect(!source.isNoteSelection)
        #expect(source.workID == work.workID)
        #expect(source.workName == "Tune")
    }
}

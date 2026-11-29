// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing

struct TemplateSourceStrandTests {
}

// MARK: -

extension TemplateSourceStrandTests {
    @Test
    func codable() throws {
        let original = Template.SourceStrand(strandID: StrandID(), name: "RH")

        #expect(try codingRoundTrip(original) == original)
    }

    @Test
    func equality() {
        let strandID = StrandID()
        let rightHand = Template.SourceStrand(strandID: strandID, name: "RH")

        #expect(rightHand == Template.SourceStrand(strandID: strandID, name: "RH"))
        #expect(rightHand != Template.SourceStrand(strandID: strandID, name: "LH"))
        #expect(rightHand != Template.SourceStrand(strandID: StrandID(), name: "RH"))
    }

    @Test
    func hashable() {
        let strandID = StrandID()
        let strands: Set<Template.SourceStrand> = [Template.SourceStrand(strandID: strandID, name: "RH"),
                                                   Template.SourceStrand(strandID: strandID, name: "RH"),
                                                   Template.SourceStrand(strandID: strandID, name: "")]

        #expect(strands.count == 2)
    }

    @Test
    func init_storesIDAndName() {
        let strandID = StrandID()
        let strand = Template.SourceStrand(strandID: strandID, name: "")

        #expect(strand.strandID == strandID)
        #expect(strand.name.isEmpty)
    }
}

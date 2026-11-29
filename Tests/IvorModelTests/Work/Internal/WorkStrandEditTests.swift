// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import Testing
import XestiTools

struct WorkStrandEditTests {
}

// MARK: -

extension WorkStrandEditTests {
    @Test
    func rename_carriesTheName() {
        guard case let .rename(name) = Work.StrandEdit.rename("Left")
        else { Issue.record("Expected a rename"); return }

        #expect(name == "Left")
    }

    @Test
    func setExtras_carriesTheExtras() {
        let extras = Extras().inserting(.ornamentNote)

        guard case let .setExtras(carried) = Work.StrandEdit.setExtras(extras)
        else { Issue.record("Expected a set-extras edit"); return }

        #expect(carried == extras)
    }

    @Test
    func shift_carriesTheIndex() {
        guard case let .shift(index) = Work.StrandEdit.shift(2)
        else { Issue.record("Expected a shift"); return }

        #expect(index == 2)
    }
}

// © 2026 John Gary Pusey (see LICENSE.md)

extension Part {

    // MARK: Internal Instance Properties

    //
    // Every instrument identity this part's tables refer to — its own table's, then each strand's
    // own, in score order — each once. Gaps refer to none.
    //
    internal var referencedInstrumentIDs: [InstrumentID] {
        var result = instrumentTable.instrumentIDs

        for strand in strands {
            for instrumentID in strand.instrumentTable?.instrumentIDs ?? [] where !result.contains(instrumentID) {
                result.append(instrumentID)
            }
        }

        return result
    }

    // MARK: Internal Instance Methods

    //
    // Every instrument this part plays, through the table each strand uses, each once, in strand
    // order then order of first use, with gaps played by `defaultID`.
    //
    internal func instrumentIDs(resolvingGapsTo defaultID: InstrumentID) -> [InstrumentID] {
        var result: [InstrumentID] = []

        for strand in strands {
            for instrumentID in instrumentTable(for: strand).instrumentIDs(resolvingGapsTo: defaultID) where !result.contains(instrumentID) {
                result.append(instrumentID)
            }
        }

        return result
    }

    internal mutating func replaceInstrumentID(_ oldID: InstrumentID,
                                               with newID: InstrumentID?) {
        instrumentTable = instrumentTable.replacingInstrumentID(oldID,
                                                                with: newID)

        for index in strands.indices {
            strands[index].instrumentTable = strands[index].instrumentTable?.replacingInstrumentID(oldID,
                                                                                                   with: newID)
        }
    }
}

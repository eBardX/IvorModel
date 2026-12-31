// © 2026 John Gary Pusey (see LICENSE.md)

extension Work.Content {

    // MARK: Internal Instance Methods

    //
    // Hands `visitor` the parts of whichever kind of content this is, and its clock.
    //
    internal func visitRenderable<Visitor: Work.RenderableContentVisitor>(_ visitor: Visitor) throws(Work.Error) -> Visitor.Result {
        switch cases {
        case let .absoluteScore(parts, tempoMap, meterTable, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(tempoMap: tempoMap,
                                                    meterTable: meterTable,
                                                    keyTable: keyTable))

        case let .absoluteWall(parts, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(keyTable: keyTable))

        case let .keyboardScore(parts, tempoMap, meterTable, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(tempoMap: tempoMap,
                                                    meterTable: meterTable,
                                                    keyTable: keyTable))

        case let .keyboardWall(parts, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(keyTable: keyTable))

        case let .standardScore(parts, tempoMap, meterTable, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(tempoMap: tempoMap,
                                                    meterTable: meterTable,
                                                    keyTable: keyTable))

        case let .standardWall(parts, keyTable):
            try visitor.visit(parts,
                              clock: RenderingClock(keyTable: keyTable))
        }
    }
}

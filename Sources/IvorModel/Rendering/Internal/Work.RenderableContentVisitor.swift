// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Internal Nested Types

    //
    // Something to do with a work's parts in their concrete types, which rendering needs, and the
    // clock that goes with them (see `Work.Content.visitRenderable(_:)`).
    //
    internal protocol RenderableContentVisitor {

        // MARK: Internal Associated Types

        associatedtype Result

        // MARK: Internal Instance Methods

        func visit(_ parts: [Part<some RenderableTime, some RenderablePitch>],
                   clock: RenderingClock) throws(Work.Error) -> Result
    }
}

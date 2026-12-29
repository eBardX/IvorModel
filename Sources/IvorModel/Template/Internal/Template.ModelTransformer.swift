// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming

extension Template {

    // MARK: Internal Nested Types

    //
    // Makes a new model from a template's, of the same time and pitch types, whichever they are
    // (see `Content.transformed(by:)`).
    //
    internal protocol ModelTransformer {

        // MARK: Internal Instance Methods

        func transform<T, P>(_ model: Model<T, P>) throws(Template.Error) -> Model<T, P> where T.DurationType: TemplateDuration
    }
}

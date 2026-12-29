// © 2026 John Gary Pusey (see LICENSE.md)

extension Template.Content {

    // MARK: Internal Instance Methods

    internal func transformed(by transformer: some Template.ModelTransformer) throws(Template.Error) -> Self {
        switch self {
        case let .absoluteScore(model):
            try .absoluteScore(transformer.transform(model))

        case let .absoluteWall(model):
            try .absoluteWall(transformer.transform(model))

        case let .keyboardScore(model):
            try .keyboardScore(transformer.transform(model))

        case let .keyboardWall(model):
            try .keyboardWall(transformer.transform(model))

        case let .standardScore(model):
            try .standardScore(transformer.transform(model))

        case let .standardWall(model):
            try .standardWall(transformer.transform(model))
        }
    }
}

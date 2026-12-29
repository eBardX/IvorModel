// © 2026 John Gary Pusey (see LICENSE.md)

extension Work {

    // MARK: Public Nested Types

    /// How a work was generated from templates: enough to generate it again, or to generate a
    /// variation with one setting changed.
    ///
    /// Generating from the same templates with the same ``options`` and ``seed`` gives the same
    /// notes.
    public struct Generation {

        // MARK: Public Initializers

        /// Creates a new generation record.
        ///
        /// - Parameter templates:  The template each of the work’s parts was generated from, in
        ///                         part order.
        /// - Parameter options:    The recipe the work was generated with.
        /// - Parameter seed:       The seed the work was generated with.
        ///
        /// - Precondition: `templates` must not be empty.
        public init(templates: [Template.OtherTemplate],
                    options: Template.AnyGenerationOptions,
                    seed: UInt64) {
            precondition(!templates.isEmpty,
                         "A work is generated from at least one template.")

            self.options = options
            self.seed = seed
            self.templates = templates
        }

        // MARK: Public Instance Properties

        /// The recipe the work was generated with.
        public let options: Template.AnyGenerationOptions

        /// The seed the work was generated with.
        public let seed: UInt64

        /// The template each of the work’s parts was generated from, in part order, with its name
        /// at the time. Never empty. A template may since have been renamed or deleted.
        ///
        /// These don’t include the templates the recipe mixes in, which are in
        /// ``Template/AnyGenerationOptions/otherTemplates``.
        public let templates: [Template.OtherTemplate]
    }
}

// MARK: - Codable

extension Work.Generation: Codable {

    // MARK: Public Initializers

    /// Creates a generation record by decoding from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted, or names no
    ///             template.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        let templates = try container.decode([Template.OtherTemplate].self,
                                             forKey: .templates)

        guard !templates.isEmpty
        else { throw DecodingError.dataCorruptedError(forKey: .templates,
                                                      in: container,
                                                      debugDescription: "No templates") }

        try self.init(templates: templates,
                      options: container.decode(Template.AnyGenerationOptions.self,
                                                forKey: .options),
                      seed: container.decode(UInt64.self,
                                             forKey: .seed))
    }

    // MARK: Private Nested Types

    private enum CodingKeys: String, CodingKey {
        case options
        case seed
        case templates
    }
}

// MARK: - Hashable

extension Work.Generation: Hashable {
}

// MARK: - Sendable

extension Work.Generation: Sendable {
}

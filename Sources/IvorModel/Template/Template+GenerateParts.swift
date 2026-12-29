// © 2026 John Gary Pusey (see LICENSE.md)

private import IvorInstrument
private import IvorTiming
private import IvorTuning
private import XestiMarkov

extension Template {

    // MARK: Public Instance Methods

    /// Returns a new work with a part generated from this template and one from each of the others,
    /// all with the given recipe.
    ///
    /// The parts are generated separately, so they share a style but don’t respond to one another.
    /// This template’s part is the same as
    /// ``generateWork(name:partName:options:seed:mixingWith:)`` gives it, and adding a template
    /// after the others leaves the rest of the parts as they were. Each stops at the first note to
    /// reach the length, so they can end up to a note apart.
    ///
    /// The work’s key — and, in score time, its tempo, meter and pickup — come from this template’s
    /// ``sourceContext``, as does its default instrument. Each part starts out at the dynamic level
    /// and pan position of its own template’s, and plays its instrument, which parts with equal
    /// ones share. The work records the templates, recipe and seed in its ``Work/generation``.
    ///
    /// - Parameter name:       The name to assign to the generated work.
    /// - Parameter partName:   The name to assign to this template’s part.
    /// - Parameter options:    The recipe to generate with. Its length must be a duration, and it
    ///                         can’t have a pitch range, allowed pitches, a start pitch, a phrase,
    ///                         a cadence or a template mix, unless `others` is empty.
    /// - Parameter seed:       The seed for the random choices made during generation.
    /// - Parameter others:     The further templates, in part order, with the names to assign to
    ///                         their parts. The same template can be used more than once.
    ///
    /// - Returns:  A new ``Work`` containing the generated note content.
    ///
    /// - Throws:   ``Template/Error/optionsNotShareable`` if several parts can’t share `options`;
    ///             ``Template/Error/incompatibleTemplates`` if one of `others` doesn’t share this
    ///             template’s pitch notation and time basis, or doesn’t support the orders and
    ///             chains `options` uses; otherwise, a ``Template/Error`` describing the first
    ///             invalid option.
    public func generateWork(name: String,
                             partName: String,
                             options: AnyGenerationOptions,
                             seed: UInt64,
                             alongside others: [(template: Template, partName: String)]) throws -> Work {
        let work = try generateWork(name: name,
                                    partName: partName,
                                    options: options,
                                    seed: seed)

        guard !others.isEmpty
        else { return work }

        let shareableOptions = options.shareableOptions

        guard shareableOptions.isShareable
        else { throw Error.optionsNotShareable }

        guard others.allSatisfy({ _suits($0.template, shareableOptions) })
        else { throw Error.incompatibleTemplates }

        //
        // The first part's generators draw their seeds from the work's own, so the other parts'
        // are drawn from a different one, lest parts repeat one another's choices.
        //
        var rng = SeededRandomNumberGenerator(seed: ~seed)

        let otherWorks = try others.map { other in
            try other.template.generateWork(name: "",
                                            partName: other.partName,
                                            options: options,
                                            seed: rng.next())
        }

        let generation = Work.Generation(templates: [OtherTemplate(self)] + others.map { OtherTemplate($0.template) },
                                         options: options,
                                         seed: seed)

        return try work._addingGeneratedParts(of: otherWorks,
                                              generation: generation)
    }

    // MARK: Private Instance Methods

    //
    // Whether a part generated from `other` can go beside one from this template with these
    // options.
    //
    private func _suits(_ other: Template,
                        _ options: any ShareableOptions) -> Bool {
        other.pitchNotation == pitchNotation
            && other.timeBasis == timeBasis
            && other.maximumOrder >= options.topOrder
            && (!options.needsPitchChain || other.chainRoles.contains(.pitch))
    }
}

// MARK: -

extension Work {

    // MARK: Fileprivate Instance Methods

    //
    // This generated work with the one part of each of `others` after its own, and `generation` as
    // its record.  A part whose instrument isn't this work's default gets an instrument table
    // entry at zero; parts with equal instruments share one definition.
    //
    fileprivate func _addingGeneratedParts(of others: [Work],
                                           generation: Generation) throws -> Work {
        var instruments = instruments
        let content = try _addingParts(of: others,
                                       to: content.body,
                                       instruments: &instruments)

        return Work(name: name,
                    content: content,
                    instruments: instruments,
                    defaultInstrumentID: defaultInstrumentID,
                    generation: generation)
    }

    // MARK: Private Instance Methods

    private func _addingParts(of others: [Work],
                              to body: some Body,
                              instruments: inout [InstrumentID: Instrument]) throws(Error) -> Content {
        var body = body

        for other in others {
            let instrument = other.defaultInstrument
            var part = try Self.matchingBody(other.content.body, to: body).parts[0]

            if instrument != defaultInstrument {
                let instrumentID = instruments.first { $0.value == instrument }?.key ?? InstrumentID()

                instruments[instrumentID] = instrument
                part.instrumentTable.insert(time: .zero,
                                            instrumentID: instrumentID)
            }

            body.parts.append(part)
        }

        var content = content

        content.body = body

        return content
    }
}

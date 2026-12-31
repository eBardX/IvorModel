// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Returns this work with the time of its grace figures said outright, for a format that can
    /// say only how much time each grace note takes, and from which note.
    ///
    /// Each figure with an execution — a placement, or amounts of its own or on its events — gets
    /// amounts on every event instead, as shares of the notes the time comes from. They add up to
    /// what the figure takes now, so it renders the same, apart from rounding in a wall work. A
    /// figure with no execution is left alone, and still follows the rules.
    ///
    /// - Returns:  The work, unlocked, with the figures’ times resolved.
    ///
    /// - Throws:   A ``Work/Error`` if the resolved work isn’t valid.
    public func resolvingGraceTimes() throws(Error) -> Work {
        try content.visitRenderable(GraceTimeResolver(work: self))
    }
}

// MARK: - Private Types

private struct GraceTimeResolver {

    // MARK: Fileprivate Instance Properties

    fileprivate let work: Work
}

// MARK: - RenderableContentVisitor

extension GraceTimeResolver: Work.RenderableContentVisitor {

    // MARK: Fileprivate Instance Methods

    //
    // Called only through its protocol, which swiftformat can’t see.
    //
    // swiftformat:disable:next unusedPrivateDeclarations
    fileprivate func visit<TimeType: RenderableTime,
                           PitchType: RenderablePitch>(_ parts: [Part<TimeType, PitchType>],
                                                       clock: RenderingClock) throws(Work.Error) -> Work {
        typealias Notes = NoteTable<TimeType, PitchType>

        func hasExecution(_ figure: Notes.GraceFigure?) -> Bool {
            guard let figure
            else { return false }

            return !(figure.execution?.isEmpty ?? true) || figure.events.contains { !($0.execution?.isEmpty ?? true) }
        }

        let renderer = Renderer(parts: parts,
                                workRules: work.interpretationRules,
                                clock: clock)
        var ornamentations: [Int: [(strand: Int, noteID: NoteID, ornamentation: Notes.Ornamentation)]] = [:]

        for (index, source) in renderer.sources.enumerated() {
            guard let ornamentation = source.ornamentation,
                  hasExecution(ornamentation.graceBefore) || hasExecution(ornamentation.graceAfter)
            else { continue }

            func resolved(_ figure: Notes.GraceFigure?,
                          isBefore: Bool) -> Notes.GraceFigure? {
                guard hasExecution(figure)
                else { return figure }

                return renderer.resolvedGraceFigure(of: index,
                                                    isBefore: isBefore,
                                                    asDurations: false) ?? figure
            }

            let changed = Notes.Ornamentation(graceBefore: resolved(ornamentation.graceBefore, isBefore: true),
                                              graceAfter: resolved(ornamentation.graceAfter, isBefore: false),
                                              ornament: ornamentation.ornament,
                                              arpeggio: ornamentation.arpeggio,
                                              fermata: ornamentation.fermata)

            ornamentations[source.part, default: []].append((source.strand, source.noteID, changed))
        }

        var result = work

        result.isLocked = false

        for (partIndex, part) in parts.enumerated() {
            guard let changed = ornamentations[partIndex]
            else { continue }

            try result.modifyPart(part.partID, as: Part<TimeType, PitchType>.self) { part in
                for (strand, noteID, ornamentation) in changed {
                    _ = try? part.strands[strand].noteTable.updateOrnamentation(noteID: noteID,
                                                                                ornamentation: ornamentation)
                }
            }
        }

        return result
    }
}

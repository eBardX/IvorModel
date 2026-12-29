// © 2026 John Gary Pusey (see LICENSE.md)

extension Template {

    // MARK: Internal Nested Types

    //
    // One part that a template source's `Work.Scope` reaches into, resolved against its work, and
    // what it takes of that part.
    //
    internal struct SourceScope {

        // MARK: Internal Initializers

        internal init(partID: PartID,
                      selection: Work.PartSelection) {
            self.partID = partID
            self.selection = selection
        }

        // MARK: Internal Instance Properties

        internal let partID: PartID
        internal let selection: Work.PartSelection
    }
}

// MARK: -

extension Template.SourceScope {

    // MARK: Internal Type Methods

    //
    // `scope` resolved against `work`: each part it reaches into, `startingPartID`'s first and
    // the rest in score order. Of several parts, those it takes no notes of are left out; a lone
    // part is kept, though it has none. It must take something.
    //
    internal static func resolve(_ scope: Work.Scope,
                                 in work: Work,
                                 startingWith startingPartID: PartID? = nil) throws(Template.Error) -> [Self] {
        let selections: [PartID: Work.PartSelection]

        do {
            selections = try scope.resolved(in: work.content.body).selections
        } catch {
            throw _templateError(error)
        }

        if let startingPartID, selections[startingPartID] == nil {
            throw .partNotFound(startingPartID)
        }

        var sources = work.partIDs.compactMap { partID in
            selections[partID].map { Self(partID: partID, selection: $0) }
        }

        if sources.count > 1 {
            sources = _havingNotes(sources, in: work.content.body)
        }

        guard !sources.isEmpty
        else { throw .sourceIsEmpty }

        if let index = sources.firstIndex(where: { $0.partID == startingPartID }) {
            sources.insert(sources.remove(at: index), at: 0)
        }

        return sources
    }

    // MARK: Internal Instance Methods

    //
    // The notes this source takes of its part among `parts`, or `nil` if the part isn't there.
    //
    internal func notes<T, P>(in parts: [Part<T, P>]) -> Template.SourceNotes<T, P>? {
        parts
            .first { $0.partID == partID }
            .map { Template.SourceNotes(part: $0, selection: selection) }
    }

    // MARK: Private Type Methods

    private static func _havingNotes(_ sources: [Self],
                                     in body: some Work.Body) -> [Self] {
        sources.filter { $0.notes(in: body.parts).map { !$0.noteTable.isEmpty } ?? false }
    }

    private static func _templateError(_ error: Work.Error) -> Template.Error {
        switch error {
        case let .unknownNoteID(noteID):
            .noteNotFound(noteID)

        case let .unknownPartID(partID):
            .partNotFound(partID)

        case let .unknownStrandID(strandID):
            .strandNotFound(strandID)

        default:
            preconditionFailure("Resolving a scope fails only for an ID that isn’t in the work.")
        }
    }
}

// MARK: - Sendable

extension Template.SourceScope: Sendable {
}

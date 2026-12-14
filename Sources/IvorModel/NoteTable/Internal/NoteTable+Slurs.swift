// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension NoteTable {

    // MARK: Internal Instance Methods

    //
    // Like `partitioned(by:)`, but a slur can't span the two tables: a slur half whose partner
    // lands in the other table is dropped, so neither table is left with a slur that never
    // starts or never ends. Halves that had no partner to begin with are left alone.
    //
    internal func partitionedSplittingSlurs(by noteIDs: Set<NoteID>) -> (taken: Self, kept: Self) {
        var drops: [NoteID: Set<Extra.Name>] = [:]

        for pair in slurPairs where noteIDs.contains(pair.start) != noteIDs.contains(pair.end) {
            drops[pair.start, default: []].insert(Extra.slurStart.name)
            drops[pair.end, default: []].insert(Extra.slurEnd.name)
        }

        let (taken, kept) = partitioned(by: noteIDs)

        return (taken._droppingExtras(drops), kept._droppingExtras(drops))
    }

    // MARK: Private Type Methods

    private static func _slurID(of extra: Extra) -> String? {
        guard case let .string(slurID)? = extra.values.first
        else { return nil }

        return slurID
    }

    // MARK: Private Instance Properties

    //
    // Each slur's start and end notes. A note holds at most one start and one end; an end is
    // read before a start on the same note, since a note that ends one slur can start the next.
    // A half with a slur ID pairs with the nearest open half of the same ID, and one without
    // pairs with the nearest open half without, so slurs nest; halves that find no partner are
    // left out.
    //
    private var slurPairs: [(start: NoteID, end: NoteID)] {
        var openByID: [String: [NoteID]] = [:]
        var openBare: [NoteID] = []
        var pairs: [(start: NoteID, end: NoteID)] = []

        for note in notes {
            guard let elements = note.extras?.elements
            else { continue }

            if let end = elements.first(where: { $0.name == Extra.slurEnd.name }) {
                let start = if let slurID = Self._slurID(of: end) {
                    openByID[slurID]?.popLast()
                } else {
                    openBare.popLast()
                }

                if let start {
                    pairs.append((start: start, end: note.noteID))
                }
            }

            if let start = elements.first(where: { $0.name == Extra.slurStart.name }) {
                if let slurID = Self._slurID(of: start) {
                    openByID[slurID, default: []].append(note.noteID)
                } else {
                    openBare.append(note.noteID)
                }
            }
        }

        return pairs
    }

    // MARK: Private Instance Methods

    //
    // This table with the extras `drops` names removed from the notes it names; a note left with
    // no extras has none.
    //
    private func _droppingExtras(_ drops: [NoteID: Set<Extra.Name>]) -> Self {
        guard notes.contains(where: { drops[$0.noteID] != nil })
        else { return self }

        return Self(notes: notes.map { note in
            guard let names = drops[note.noteID],
                  let extras = note.extras
            else { return note }

            let remaining = Extras(elements: extras.elements.filter { !names.contains($0.name) })

            return StoredNote(noteID: note.noteID,
                              attack: note.attack,
                              duration: note.duration,
                              startPitch: note.startPitch,
                              endPitch: note.endPitch,
                              extras: remaining.isEmpty ? nil : remaining,
                              ornamentation: note.ornamentation)
        })
    }
}

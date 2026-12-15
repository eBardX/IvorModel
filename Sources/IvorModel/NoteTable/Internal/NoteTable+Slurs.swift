// © 2026 John Gary Pusey (see LICENSE.md)

internal import XestiTools

extension NoteTable {

    // MARK: Internal Instance Properties

    //
    // The IDs the slur halves on this table's notes carry.
    //
    internal var slurIDs: Set<String> {
        var slurIDs: Set<String> = []

        for note in notes {
            for element in note.extras?.elements ?? [] where Self._isSlurHalf(element) {
                if let slurID = Self._slurID(of: element) {
                    slurIDs.insert(slurID)
                }
            }
        }

        return slurIDs
    }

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

    //
    // This table with each slur ID that `usedIDs` holds changed to the lowest number, from 1,
    // that neither `usedIDs` nor this table uses, so that notes landing in a strand whose slurs
    // use those IDs can't pair with them. Both halves of a slur share its ID, so they change
    // alike. MusicXML numbers slurs from 1 to 16, reusing them, so the new IDs stay small.
    //
    internal func renamingSlurIDs(avoiding usedIDs: Set<String>) -> Self {
        let ownIDs = slurIDs
        var taken = usedIDs.union(ownIDs)
        var renames: [String: String] = [:]
        var next = 1

        for slurID in ownIDs.sorted() where usedIDs.contains(slurID) {
            while taken.contains(String(next)) {
                next += 1
            }

            renames[slurID] = String(next)
            taken.insert(String(next))
        }

        guard !renames.isEmpty
        else { return self }

        return Self(notes: notes.map { note in
            guard let extras = note.extras,
                  extras.elements.contains(where: { Self._renamedSlur($0, renames) != nil })
            else { return note }

            let elements = extras.elements.map { Self._renamedSlur($0, renames) ?? $0 }

            return StoredNote(noteID: note.noteID,
                              attack: note.attack,
                              duration: note.duration,
                              startPitch: note.startPitch,
                              endPitch: note.endPitch,
                              extras: Extras(elements: elements),
                              ornamentation: note.ornamentation)
        })
    }

    // MARK: Private Type Methods

    private static func _isSlurHalf(_ extra: Extra) -> Bool {
        extra.name == Extra.slurStart.name || extra.name == Extra.slurEnd.name
    }

    //
    // `extra` with its slur ID renamed as `renames` maps it, or `nil` if it isn't a slur half
    // whose ID `renames` maps.
    //
    private static func _renamedSlur(_ extra: Extra,
                                     _ renames: [String: String]) -> Extra? {
        guard _isSlurHalf(extra),
              let slurID = _slurID(of: extra),
              let newID = renames[slurID]
        else { return nil }

        return Extra(name: extra.name,
                     values: [.string(newID)] + extra.values.dropFirst())
    }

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

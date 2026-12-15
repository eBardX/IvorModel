// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiTools

extension Work {

    // MARK: Internal Nested Types

    //
    // Notes gathered, from one strand after another, to land in one strand: renewed or
    // regrouped as each source needs, with slur IDs kept clear of the destination's and of each
    // other's, so slurs from different strands can't pair once they share one.
    //
    internal struct NoteArrivals<TimeType: TimeProtocol, PitchType: PitchProtocol> {

        // MARK: Internal Initializers

        internal init<WorkBody: Body>(body: WorkBody,
                                      destination: (part: Int, strand: Int)) where WorkBody.TimeType == TimeType, WorkBody.PitchType == PitchType {
            let part = body.parts[destination.part]

            self.destination = destination
            self.nextGroup = part.unusedArpeggioGroup.uintValue
            self.usedSlurIDs = part.strands[destination.strand].noteTable.slurIDs
        }

        // MARK: Internal Instance Properties

        //
        // The ID of each copy, by its original's.
        //
        internal private(set) var copies: [NoteID: NoteID] = [:]

        // MARK: Private Instance Properties

        private let destination: (part: Int, strand: Int)

        private var arrived = NoteTable<TimeType, PitchType>()

        //
        // The fresh arpeggio group each source part's groups got, by the part's index. Kept from
        // one strand to the next, since a roll can span the strands of its part.
        //
        private var freshGroups: [Int: [ArpeggioGroup: ArpeggioGroup]] = [:]

        private var nextGroup: UInt
        private var usedSlurIDs: Set<String>
    }
}

// MARK: -

extension Work.NoteArrivals {

    // MARK: Internal Instance Methods

    //
    // Gathers `notes`, from one strand: under new IDs if `renewingNoteIDs`, and, if
    // `regroupingPart` gives the index of the part they come from, with each of that part's
    // arpeggio groups given a fresh one in the destination's part. If it's `nil`, they keep
    // their groups.
    //
    internal mutating func add(_ notes: NoteTable<TimeType, PitchType>,
                               renewingNoteIDs: Bool,
                               regroupingPart: Int?) {
        var notes = notes

        if renewingNoteIDs {
            notes = NoteTable(notes: notes.notes.map { note in
                let copy = note.renewingNoteID()

                copies[note.noteID] = copy.noteID

                return copy
            })
        }

        if let regroupingPart {
            var groups = freshGroups[regroupingPart] ?? [:]

            for group in notes.arpeggioGroups.sorted() where groups[group] == nil {
                groups[group] = ArpeggioGroup(uintValue: nextGroup).require()
                nextGroup += 1
            }

            freshGroups[regroupingPart] = groups
            notes = notes.regroupingArpeggios(groups)
        }

        notes = notes.renamingSlurIDs(avoiding: usedSlurIDs)
        usedSlurIDs.formUnion(notes.slurIDs)
        arrived.merge(with: notes)
    }

    //
    // Puts the gathered notes into the destination strand of `body`.
    //
    internal func land<WorkBody: Work.Body>(in body: inout WorkBody) where WorkBody.TimeType == TimeType, WorkBody.PitchType == PitchType {
        body.parts[destination.part].strands[destination.strand].noteTable.merge(with: arrived)
    }
}

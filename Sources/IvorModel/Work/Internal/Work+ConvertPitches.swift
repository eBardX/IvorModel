// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTiming
internal import IvorTuning
internal import XestiNumbers

extension Work {

    // MARK: Internal Type Methods

    //
    // One note table with its pitches converted, as the only strand of a part would be.
    //
    internal static func convertPitches<TimeType: TimeProtocol,
                                        FromPitchType: PitchProtocol,
                                        ToPitchType: PitchProtocol>(in noteTable: NoteTable<TimeType, FromPitchType>,
                                                                    using convert: ([FromPitchType]) -> [ToPitchType?],
                                                                    dropsUnconvertibleNotes: Bool) -> NoteTable<TimeType, ToPitchType>? {
        convertPitches(in: [[noteTable]],
                       using: { pitches, _ in convert(pitches) },
                       dropsUnconvertibleNotes: dropsUnconvertibleNotes)[0]?.first
    }

    //
    // `parts` — each a part's note tables, one a strand — with their pitches converted in one
    // batch, by `convert`, in performance order across all of them (see below), so a
    // context-aware speller hears the music as a listener does. `convert` also takes when each
    // pitch sounds and in which part. The parts and their tables come back in the same order.
    //
    // A part comes back as `nil` if one of its pitches can't be converted, which is no failure of
    // the others, unless `dropsUnconvertibleNotes` is set: then an unconvertible main pitch drops
    // its note, and an unconvertible grace or partner pitch drops only its figure or ornament.
    // Each note gets a fresh ID, unless `keepsNoteIDs` is set, as respelling needs.
    //
    internal static func convertPitches<TimeType: TimeProtocol,
                                        FromPitchType: PitchProtocol,
                                        ToPitchType: PitchProtocol>(in parts: [[NoteTable<TimeType, FromPitchType>]],
                                                                    using convert: ([FromPitchType], [NoteContext]) -> [ToPitchType?],
                                                                    dropsUnconvertibleNotes: Bool,
                                                                    keepsNoteIDs: Bool = false) -> [[NoteTable<TimeType, ToPitchType>]?] {
        let oldNotes = parts.flatMap { $0.map(\.notes) }
        let partIndices = parts.indices.flatMap { part in parts[part].map { _ in part } }
        let refs = oldNotes.indices.flatMap { table in oldNotes[table].indices.map { (table: table, note: $0) } }

        //
        // A context-aware pitch speller needs the pitches in performance order: by onset, then
        // from low to high within a chord, whatever part or strand each note is in (ties go to
        // the earlier table, then the earlier note, so the order is always the same). A note with portamento contributes its
        // end pitch right after its start pitch. A note’s grace figure before it comes just
        // before its own pitches, its ornament’s written partner pitches just after them, and its
        // figure after it last.
        //
        let order = refs.sorted { lhs, rhs in
            let left = oldNotes[lhs.table][lhs.note]
            let right = oldNotes[rhs.table][rhs.note]

            if left.attack != right.attack {
                return left.attack < right.attack
            }

            if left.startPitch != right.startPitch {
                return left.startPitch < right.startPitch
            }

            return (lhs.table, lhs.note) < (rhs.table, rhs.note)
        }

        var pitches: [FromPitchType] = []
        var contexts: [NoteContext] = []
        let empty = NotePositions(after: 0..<0, before: 0..<0, end: 0, partner: 0..<0, start: 0)
        var positions = oldNotes.map { Array(repeating: empty, count: $0.count) }

        func append(_ newPitches: [FromPitchType]) -> Range<Int> {
            let lowerBound = pitches.count

            pitches.append(contentsOf: newPitches)

            return lowerBound..<pitches.count
        }

        for ref in order {
            let note = oldNotes[ref.table][ref.note]
            let ornamentation = note.ornamentation

            positions[ref.table][ref.note].before = append(ornamentation?.graceBefore?.pitches ?? [])
            positions[ref.table][ref.note].start = pitches.count

            pitches.append(note.startPitch)

            if note.endPitch != note.startPitch {
                pitches.append(note.endPitch)
            }

            positions[ref.table][ref.note].end = pitches.count - 1
            positions[ref.table][ref.note].partner = append(ornamentation?.ornament?.pitches ?? [])
            positions[ref.table][ref.note].after = append(ornamentation?.graceAfter?.pitches ?? [])

            // Every pitch of a note, its grace and partner pitches included, sounds with it.
            contexts += Array(repeating: _context(attack: note.attack,
                                                  duration: note.duration,
                                                  part: partIndices[ref.table]),
                              count: pitches.count - contexts.count)
        }

        let convertedPitches = convert(pitches, contexts)
        var tables = zip(oldNotes, positions).map { notes, positions in
            _converted(notes,
                       convertedPitches: convertedPitches,
                       positions: positions,
                       dropsUnconvertibleNotes: dropsUnconvertibleNotes,
                       keepsNoteIDs: keepsNoteIDs)
        }.makeIterator()

        return parts.map { part in
            let partTables = part.compactMap { _ in tables.next()?.flatMap(\.self) }

            return partTables.count == part.count ? partTables : nil
        }
    }

    // MARK: Private Type Aliases

    //
    // `.some` of a note's converted ornamentation (`.some(nil)` for none), or `nil` if the
    // conversion as a whole must fail.
    //
    private typealias ConvertedOrnamentation<TimeType: TimeProtocol, PitchType: PitchProtocol> = NoteOrnamentation<TimeType, PitchType>??
    private typealias NoteOrnamentation<TimeType: TimeProtocol, PitchType: PitchProtocol> = NoteTable<TimeType, PitchType>.Ornamentation

    // MARK: Private Type Methods

    //
    // When a note sounds, as a pitch speller takes it: in whole notes, with two seconds to the
    // whole note in wall time.
    //
    private static func _context<TimeType: TimeProtocol>(attack: TimeType,
                                                         duration: TimeType.DurationType,
                                                         part: Int) -> NoteContext {
        switch (attack, duration) {
        case let (attack as ScoreTime, duration as ScoreDuration):
            NoteContext(attack: attack.numberValue.doubleValue,
                        duration: duration.numberValue.doubleValue,
                        part: part)

        case let (attack as WallTime, duration as WallDuration):
            NoteContext(attack: attack.doubleValue / 2,
                        duration: duration.doubleValue / 2,
                        part: part)

        default:
            preconditionFailure("Unknown time type \(TimeType.self)")
        }
    }

    //
    // One table's notes with their converted pitches, at `positions`. `nil` if one couldn't be
    // converted, unless `dropsUnconvertibleNotes` is set.
    //
    private static func _converted<TimeType: TimeProtocol,
                                   ToPitchType: PitchProtocol>(_ oldNotes: [NoteTable<TimeType, some PitchProtocol>.StoredNote],
                                                               convertedPitches: [ToPitchType?],
                                                               positions: [NotePositions],
                                                               dropsUnconvertibleNotes: Bool,
                                                               keepsNoteIDs: Bool) -> NoteTable<TimeType, ToPitchType>? {
        var notes: [NoteTable<TimeType, ToPitchType>.StoredNote] = []

        for (note, position) in zip(oldNotes, positions) {
            guard let startPitch = convertedPitches[position.start],
                  let endPitch = convertedPitches[position.end]
            else {
                if dropsUnconvertibleNotes { continue }

                return nil
            }

            guard let ornamentation = _converted(note.ornamentation,
                                                 convertedPitches: convertedPitches,
                                                 positions: position,
                                                 dropsUnconvertibleNotes: dropsUnconvertibleNotes)
            else { return nil }

            notes.append(NoteTable<TimeType, ToPitchType>.StoredNote(noteID: keepsNoteIDs ? note.noteID : NoteID(),
                                                                     attack: note.attack,
                                                                     duration: note.duration,
                                                                     startPitch: startPitch,
                                                                     endPitch: endPitch,
                                                                     extras: note.extras,
                                                                     ornamentation: NoteTable.fittingPartner(ornamentation,
                                                                                                             startPitch: startPitch)))
        }

        return NoteTable(notes: notes)
    }

    //
    // A note's ornamentation carried into the new pitch type, each slot with its own converted
    // pitches (at `positions`, in the order the slot lists them). A slot with a pitch that
    // couldn't be converted is dropped on its own when `dropsUnconvertibleNotes` is set — the
    // note keeps its other slots — and otherwise fails the conversion: `nil`. `.some(nil)` for a
    // note with no ornamentation.
    //
    private static func _converted<TimeType: TimeProtocol,
                                   FromPitchType: PitchProtocol,
                                   ToPitchType: PitchProtocol>(_ ornamentation: NoteOrnamentation<TimeType, FromPitchType>?,
                                                               convertedPitches: [ToPitchType?],
                                                               positions: NotePositions,
                                                               dropsUnconvertibleNotes: Bool) -> ConvertedOrnamentation<TimeType, ToPitchType> {
        typealias Converter = NoteTable<TimeType, FromPitchType>.Converter<TimeType, ToPitchType>

        guard let ornamentation
        else { return .some(nil) }

        func converter(_ range: Range<Int>) -> Converter {
            var index = range.lowerBound

            return Converter(pitch: { _ in
                                 guard index < range.upperBound,
                                       let pitch = convertedPitches[index]
                                 else { throw ConversionFailure() }

                                 index += 1

                                 return pitch
                             },
                             duration: { $0 })
        }

        var failed = false

        func slot<Value, Result>(_ value: Value?,
                                 _ convert: (Value) throws -> Result) -> Result? {
            guard let value
            else { return nil }

            guard let result = try? convert(value)
            else { failed = true; return nil }

            return result
        }

        let noPitches = converter(0..<0)
        let graceBefore = slot(ornamentation.graceBefore, converter(positions.before).graceFigure)
        let graceAfter = slot(ornamentation.graceAfter, converter(positions.after).graceFigure)
        let ornament = slot(ornamentation.ornament, converter(positions.partner).ornament)
        let arpeggio = slot(ornamentation.arpeggio, noPitches.arpeggio)
        let fermata = slot(ornamentation.fermata, noPitches.fermataConverter.fermata)
        let result = NoteTable<TimeType, ToPitchType>.Ornamentation(graceBefore: graceBefore,
                                                                    graceAfter: graceAfter,
                                                                    ornament: ornament,
                                                                    arpeggio: arpeggio,
                                                                    fermata: fermata)

        guard !failed || dropsUnconvertibleNotes
        else { return nil }

        return .some(result)
    }
}

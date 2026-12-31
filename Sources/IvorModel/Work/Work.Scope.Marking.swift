// © 2026 John Gary Pusey (see LICENSE.md)

public import IvorTiming
public import IvorTuning

internal import XestiTools

extension Work.Scope {

    // MARK: Public Nested Types

    /// A kind of marking a note can have, for criteria to find: an articulation, an ornament, a
    /// slur’s end, or the like. Some are ``Extra``s and others the note’s ornamentation; the
    /// difference doesn’t show here.
    public enum Marking {
        /// An accent.
        case accent

        /// Any of the articulations.
        case anyArticulation

        /// Any of the ornaments, a fermata among them.
        case anyOrnament

        /// A breath mark.
        case breathMark

        /// A down-bow.
        case downBow

        /// A fermata.
        case fermata

        /// A fingering.
        case fingering

        /// A grace figure, before or after the note.
        case graceFigure

        /// A harmonic.
        case harmonic

        /// A marcato.
        case marcato

        /// A mordent.
        case mordent

        /// An articulation Ivor has no name of its own for, such as a spiccato.
        case otherArticulation

        /// A pizzicato.
        case pizzicato

        /// A rolled chord’s sign.
        case roll

        /// The end of a slur.
        case slurEnd

        /// The start of a slur.
        case slurStart

        /// A staccato.
        case staccato

        /// A tenuto.
        case tenuto

        /// A tremolo.
        case tremolo

        /// A trill.
        case trill

        /// A turn.
        case turn

        /// An up-bow.
        case upBow
    }
}

// MARK: -

extension Work.Scope.Marking {

    // MARK: Public Type Properties

    /// The articulations, each a kind of its own.
    public static let articulations: [Self] = [.accent,
                                               .breathMark,
                                               .downBow,
                                               .marcato,
                                               .otherArticulation,
                                               .pizzicato,
                                               .staccato,
                                               .tenuto,
                                               .upBow]

    // MARK: Public Instance Methods

    /// Returns a Boolean value indicating whether a note has this marking.
    ///
    /// - Parameter note:   The note to test.
    ///
    /// - Returns:  `true` if the note has it.
    public func isOn(_ note: NoteTable<some TimeProtocol, some PitchProtocol>.Note) -> Bool {
        let ornamentation = note.ornamentation

        switch self {
        case .accent,
             .breathMark,
             .downBow,
             .fingering,
             .harmonic,
             .marcato,
             .otherArticulation,
             .pizzicato,
             .slurEnd,
             .slurStart,
             .staccato,
             .tenuto,
             .turn,
             .upBow:
            guard let name = extraName
            else { return false }

            return note.extras?.elements.contains { $0.name == name } ?? false

        case .anyArticulation:
            return Self.articulations.contains { $0.isOn(note) }

        case .anyOrnament:
            return !(ornamentation?.isEmpty ?? true) || Self.turn.isOn(note)

        case .fermata:
            return ornamentation?.fermata != nil

        case .graceFigure:
            return ornamentation?.graceBefore != nil || ornamentation?.graceAfter != nil

        case .mordent:
            return ornamentation?.ornament?.sign == .mordent

        case .roll:
            return ornamentation?.arpeggio != nil

        case .tremolo:
            if case .tremolo? = ornamentation?.ornament?.sign {
                return true
            }

            return false

        case .trill:
            return ornamentation?.ornament?.sign == .trill
        }
    }

    // MARK: Private Instance Properties

    //
    // The name of the extra this marking is, if it's one.
    //
    private var extraName: Extra.Name? {
        switch self {
        case .accent:
            Extra.accent.name

        case .anyArticulation,
             .anyOrnament,
             .fermata,
             .graceFigure,
             .mordent,
             .roll,
             .tremolo,
             .trill:
            nil

        case .breathMark:
            Extra.breathMark.name

        case .downBow:
            Extra.downBow.name

        case .fingering:
            Extra.fingering.name

        case .harmonic:
            Extra.harmonic.name

        case .marcato:
            Extra.marcato.name

        case .otherArticulation:
            Extra.articulation.name

        case .pizzicato:
            Extra.pizzicato.name

        case .slurEnd:
            Extra.slurEnd.name

        case .slurStart:
            Extra.slurStart.name

        case .staccato:
            Extra.staccato.name

        case .tenuto:
            Extra.tenuto.name

        case .turn:
            Extra.turn.name

        case .upBow:
            Extra.upBow.name
        }
    }
}

// MARK: - CaseIterable

extension Work.Scope.Marking: CaseIterable {
}

// MARK: - Equatable

extension Work.Scope.Marking: Equatable {
}

// MARK: - Hashable

extension Work.Scope.Marking: Hashable {
}

// MARK: - Sendable

extension Work.Scope.Marking: Sendable {
}

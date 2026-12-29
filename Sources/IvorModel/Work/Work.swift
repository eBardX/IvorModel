// © 2025–2026 John Gary Pusey (see LICENSE.md)

public import IvorInstrument
public import IvorSMPTE
public import IvorTiming
public import IvorTuning
public import XestiTools

private import Foundation

/// A musical work containing parts and associated data.
public struct Work {

    // MARK: Public Initializers

    /// Creates a new work with the given name, content, SMPTE start time, descriptive information,
    /// extras, interpretation rules, target grade, instrument change time, instrument
    /// definitions, realizations and generation records.
    ///
    /// - Parameter name:                   The display name of the work. Its whitespace is
    ///                                     normalized to a single line. Defaults to an empty
    ///                                     string.
    /// - Parameter content:                The ``Work/Content`` holding the parts. Defaults to an
    ///                                     empty standard-score content with an empty tempo map, an
    ///                                     empty meter table and an empty key table.
    /// - Parameter smpteStartTime:         The SMPTE timecode at which the work’s wall time zero
    ///                                     falls. Defaults to ``defaultSMPTEStartTime``.
    /// - Parameter info:                   The descriptive ``Work/Info`` of the work. Defaults to
    ///                                     empty information.
    /// - Parameter extras:                 Format-specific data about the work as a whole. Empty
    ///                                     extras are stored as `nil`. Defaults to `nil`.
    /// - Parameter interpretationRules:    How the work plays its ornaments, fermatas and caesuras.
    ///                                     Empty rules are stored as `nil`. Defaults to `nil`.
    /// - Parameter targetGrade:            The players the work is written for, which a part can
    ///                                     override. Defaults to `.professional`.
    /// - Parameter instrumentChangeTime:   How long a player needs to change instruments partway
    ///                                     through a part, or `nil` for
    ///                                     ``Work/defaultInstrumentChangeTime``. Defaults to `nil`.
    /// - Parameter instruments:            The work’s instrument definitions, by identity. Every
    ///                                     identity `content`’s instrument tables and
    ///                                     `realizations` refer to must be among them. Defaults
    ///                                     to none.
    /// - Parameter defaultInstrumentID:    The identity of the instrument definition that plays
    ///                                     wherever an instrument table leaves a gap, which must
    ///                                     be a key of `instruments`; or `nil` to add a copy of
    ///                                     `Instrument.vanilla` under a fresh identity and make
    ///                                     it the default. Defaults to `nil`.
    /// - Parameter realizations:           The ways the work can be realized when it plays, in
    ///                                     order. Must be non-empty, with distinct realization IDs.
    ///                                     Part tables for parts not in `content` are dropped.
    ///                                     Defaults to a single, empty realization named
    ///                                     ``defaultRealizationName``.
    /// - Parameter generation:             How the work was generated from templates, or `nil` if
    ///                                     it wasn’t. Defaults to `nil`.
    /// - Parameter strandGenerations:      How strands of the work were generated from templates
    ///                                     (see ``strandGenerations``). Records that don’t suit
    ///                                     `content` are dropped. Defaults to none.
    ///
    /// - Precondition: `realizations` must be non-empty, with distinct realization IDs.
    /// - Precondition: `defaultInstrumentID`, if given, must be a key of `instruments`, and every
    ///                 instrument identity that `content` and `realizations` refer to must be one
    ///                 too.
    public init(name: String = "",
                content: Content? = nil,
                smpteStartTime: SMPTETime = Self.defaultSMPTEStartTime,
                info: Info = Info(),
                extras: Extras? = nil,
                interpretationRules: InterpretationRules? = nil,
                targetGrade: Instrument.TargetGrade = .professional,
                instrumentChangeTime: PositiveDuration<WallDuration>? = nil,
                instruments: [InstrumentID: Instrument] = [:],
                defaultInstrumentID: InstrumentID? = nil,
                realizations: [Realization] = [Realization(name: Self.defaultRealizationName)],
                generation: Generation? = nil,
                strandGenerations: [StrandGeneration] = []) {
        precondition(Self.firstRealizationError(in: realizations) == nil,
                     "Realizations must be non-empty, with distinct realization IDs.")

        var instruments = instruments
        let defaultID: InstrumentID

        if let defaultInstrumentID {
            precondition(instruments[defaultInstrumentID] != nil,
                         "The default instrument must be one of the work’s instruments.")

            defaultID = defaultInstrumentID
        } else {
            defaultID = InstrumentID()

            instruments[defaultID] = .vanilla
        }

        let content = content ?? .standardScore([],
                                                TempoMap(),
                                                MeterTable(),
                                                KeyTable())
        let instrumentIDs = Set(instruments.keys)

        precondition(content.firstUnknownInstrumentID(in: instrumentIDs) == nil,
                     "Every instrument the content refers to must be one of the work’s instruments.")
        precondition(Self.firstUnknownInstrumentID(in: realizations, among: instrumentIDs) == nil,
                     "Every instrument a realization assigns must be one of the work’s instruments.")

        self.unsafeContent = content
        self.defaultInstrumentID = defaultID
        self.extras = Self._normalized(extras)
        self.generation = generation
        self.info = info
        self.instrumentChangeTime = instrumentChangeTime
        self.instruments = instruments
        self.interpretationRules = Self._normalized(interpretationRules)
        self.isLocked = false
        self.name = name.normalizingWhitespace()
        self.realizations = realizations
        self.smpteStartTime = smpteStartTime
        self.strandGenerations = strandGenerations
        self.targetGrade = targetGrade
        self.workID = WorkID()
        self.version = Self.currentVersion

        removeOrphanedTables()
        removeOrphanedStrandGenerations()
    }

    // MARK: Public Instance Properties

    /// How this work was generated from templates, or `nil` if it wasn’t.
    ///
    /// It records how the work began: editing the work leaves it in place, and
    /// ``duplicated()`` keeps it. Methods that return a work with converted content, such as
    /// ``warped(appliesFermataHolds:)``, leave it out, since the recipe no longer reproduces that
    /// content.
    public let generation: Generation?

    /// The file format version of the work.
    public let version: Int

    /// The unique ID of the work.
    public let workID: WorkID

    /// The identity of the instrument definition that plays wherever an instrument table leaves a
    /// gap: before its first entry, throughout an empty table, and from an entry that refers to no
    /// instrument. Always a key of ``instruments``.
    ///
    /// To change it, use ``setDefaultInstrument(_:)``.
    public internal(set) var defaultInstrumentID: InstrumentID

    /// Format-specific data about the work as a whole, or `nil` if there is none, such as the
    /// ``XestiTools/Extra/midiTimeCode`` of the Standard MIDI File it was imported from.
    ///
    /// It describes the whole work rather than any moment in it, so no transform moves or changes
    /// it. Empty extras are stored as `nil`. To change it, use ``modifyExtras(_:)``.
    public internal(set) var extras: Extras?

    /// Descriptive information about this work.
    ///
    /// It is about the work, not part of its identity, so it plays no part in comparing works.
    /// To change it, use ``modifyInfo(_:)``.
    public internal(set) var info: Info

    /// How long a player of this work needs to put down one instrument and pick up another partway
    /// through a part, or `nil` for ``defaultInstrumentChangeTime``. An instrument’s own
    /// `Instrument.Profile.changeTime` overrides it (see ``playabilityIssues(context:)``).
    ///
    /// It’s in wall time whatever the time basis, so no transform or conversion changes it. To
    /// change it, use ``setInstrumentChangeTime(_:)``.
    public internal(set) var instrumentChangeTime: PositiveDuration<WallDuration>?

    /// The instrument definitions of this work, by identity. Never empty.
    ///
    /// Instrument tables and realizations refer to definitions by identity, and every identity
    /// they refer to is a key here. Definitions are part of the music — their names and programs
    /// reach every export — so ``isLocked`` covers them. To change them, use
    /// ``addInstrument(_:)``, ``modifyInstrument(_:_:)``, ``setDefaultInstrument(_:)``,
    /// ``removeInstrument(_:)`` or ``replaceInstrument(_:with:)``.
    public internal(set) var instruments: [InstrumentID: Instrument]

    /// How this work plays its ornaments, fermatas and caesuras, or `nil` for the built-in
    /// defaults. A part’s own ``Part/interpretationRules`` override these field by field (see
    /// ``InterpretationRules/resolved(work:part:)``).
    ///
    /// Every rule is time-neutral, so no transform or conversion changes them. Empty rules are
    /// stored as `nil`. To change them, use ``setInterpretationRules(_:)``.
    public internal(set) var interpretationRules: InterpretationRules?

    /// A Boolean value indicating whether this work is locked.
    ///
    /// A locked work cannot be modified until it is unlocked. Every method that would change its
    /// ``content``, ``extras``, ``info``, ``instruments``, ``instrumentChangeTime``,
    /// ``defaultInstrumentID``, ``interpretationRules``, ``name``, ``smpteStartTime`` or
    /// ``targetGrade`` throws ``Work/Error/workIsLocked`` instead, and ``Project/removeWork(_:)``
    /// refuses to remove it. The lock protects the music only: a locked work’s ``realizations`` can
    /// still be changed. Methods that return a new work, such as ``duplicated()`` or
    /// ``warped(appliesFermataHolds:)``, leave this work untouched and so are always permitted.
    /// Setting `isLocked` itself is always permitted, so a locked work can always be unlocked.
    public var isLocked: Bool

    /// The display name of the work, with whitespace normalized to a single line.
    ///
    /// To change it, use ``rename(to:)``.
    public internal(set) var name: String

    /// The ways this work can be realized when it plays, in order. Never empty, and no two share
    /// a realization ID.
    ///
    /// Not part of the music, so not covered by ``isLocked``, and kept in step with the parts and
    /// instruments: removing a part removes its tables, duplicating one copies them, and removing
    /// an instrument removes its assignments. To change them, use
    /// ``replaceRealizations(with:)`` or ``modifyRealization(_:_:)``.
    public internal(set) var realizations: [Realization]

    /// The SMPTE timecode at which the work’s wall time zero falls.
    ///
    /// Its frame rate is the one the work’s times are shown and entered in when shown as timecode.
    /// It only has meaning for wall-time content, but is kept whatever the time basis, so it isn’t
    /// lost if the content is converted to score time and back. To change it, use
    /// ``setSMPTEStartTime(_:)``.
    public internal(set) var smpteStartTime: SMPTETime

    /// How strands of this work were generated from templates, one record for each that was, in the
    /// order they were generated.
    ///
    /// Editing or moving a strand leaves its record in place (see
    /// ``strandMatchesGeneration(_:from:)``), and removing the strand drops it. ``duplicated()``
    /// keeps the records. A copy of a strand within a work has none, and neither does a work with
    /// converted content, such as ``warped(appliesFermataHolds:)`` returns, since a recipe’s
    /// pitches and times are of the original kind.
    public internal(set) var strandGenerations: [StrandGeneration]

    /// The players this work is written for: what its notes are checked against beyond the
    /// possible range (see ``playabilityIssues(context:)``). A part’s own
    /// ``Part/targetGrade`` overrides it (see ``targetGrade(for:)``).
    ///
    /// It’s time-neutral, so no transform or conversion changes it. To change it, use
    /// ``setTargetGrade(_:)``.
    public internal(set) var targetGrade: Instrument.TargetGrade

    // MARK: Private Instance Properties

    //
    // Bypasses `content`'s locked-check setter — only for use by this type's own initializers and
    // `Codable` conformance, where decoding must always succeed regardless of the decoded
    // `isLocked` value.
    //
    private var unsafeContent: Content
}

// MARK: -

extension Work {

    // MARK: Public Type Properties

    /// The current work file format version.
    public static let currentVersion = 1

    /// How long a player needs to change instruments if neither the work nor the instrument says:
    /// 5 seconds.
    public static let defaultInstrumentChangeTime = PositiveDuration(WallDuration(uintValue: 5_000_000).require()).require()

    /// The name of the realization a work has unless given others.
    public static let defaultRealizationName = "Default"

    /// The SMPTE start time a work has unless given another: 00:00:00:00 at 25 fps.
    public static let defaultSMPTEStartTime = SMPTETime(frameRate: .fps25,
                                                        frameCount: 0,
                                                        subframe: 0)!  // swiftlint:disable:this force_unwrapping

    // MARK: Public Instance Properties

    /// The musical content of the work.
    ///
    /// To replace it, use ``replaceContent(with:)``.
    public internal(set) var content: Content {
        get { unsafeContent }
        set {
            //
            // Every public mutator checks `isLocked` (via `ensureUnlocked()`) before it gets here,
            // so reaching this with a locked work is a bug in this package.
            //
            precondition(!isLocked, "Cannot assign content to a locked work.")

            unsafeContent = newValue

            removeOrphanedTables()
            removeOrphanedStrandGenerations()
        }
    }

    /// The meter table associated with score-time content, or `nil` for wall-time content.
    public var meterTable: MeterTable? {
        (content.body as? any ScoreTimeBody)?.meterTable
    }

    /// The total number of notes across all parts in this work.
    public var noteCount: Int {
        content.body.noteCount
    }

    /// The number of parts in this work.
    public var partCount: Int {
        content.body.partCount
    }

    /// The pitch notation used by this work.
    public var pitchNotation: PitchNotation {
        content.pitchNotation
    }

    /// The pitch range spanned by all parts, or `nil` if the work contains no notes.
    ///
    /// Both bounds always share the same underlying pitch type — `Frequency`,
    /// `NoteNumber`, or `Pitch` — as determined by ``pitchNotation``.
    public var pitchRange: (lowerBound: any PitchProtocol, upperBound: any PitchProtocol)? {
        content.body.pitchRange
    }

    /// The key table of score-time content, or `nil` for wall-time content.
    public var scoreKeyTable: KeyTable<ScoreTime>? {
        (content.body as? any ScoreTimeBody)?.keyTable
    }

    /// The score-time range spanned by all score-time parts, or `nil` for wall-time content.
    public var scoreTimeRange: ClosedRange<ScoreTime>? {
        (content.body as? any ScoreTimeBody)?.scoreTimeRange
    }

    /// The tempo map associated with score-time content, or `nil` for wall-time content.
    public var tempoMap: TempoMap? {
        (content.body as? any ScoreTimeBody)?.tempoMap
    }

    /// The time basis used by this work.
    public var timeBasis: TimeBasis {
        content.timeBasis
    }

    /// The key table of wall-time content, or `nil` for score-time content.
    public var wallKeyTable: KeyTable<WallTime>? {
        (content.body as? any WallTimeBody)?.keyTable
    }

    /// The wall-time range spanned by all wall-time parts, or `nil` for score-time content.
    public var wallTimeRange: ClosedRange<WallTime>? {
        (content.body as? any WallTimeBody)?.wallTimeRange
    }

    // MARK: Public Instance Methods

    /// Returns a copy of this work with the same content, ``smpteStartTime``, ``info``,
    /// ``extras``, ``interpretationRules``, ``targetGrade``, ``instrumentChangeTime``,
    /// ``instruments``, ``defaultInstrumentID``,
    /// ``realizations``, ``generation`` and ``strandGenerations`` but a distinct, freshly minted
    /// ``WorkID``.
    ///
    /// The copy’s parts, instruments and realizations keep their IDs, which are unique only
    /// within a work.
    ///
    /// - Returns:  The copy.
    public func duplicated() -> Self {
        Self(name: name,
             content: content,
             smpteStartTime: smpteStartTime,
             info: info,
             extras: extras,
             interpretationRules: interpretationRules,
             targetGrade: targetGrade,
             instrumentChangeTime: instrumentChangeTime,
             instruments: instruments,
             defaultInstrumentID: defaultInstrumentID,
             realizations: realizations,
             generation: generation,
             strandGenerations: strandGenerations)
    }

    /// Edits the extras of this work in place.
    ///
    /// Empty extras left by `body` are stored as `nil`.
    ///
    /// - Parameter body:   A closure that edits the extras it is passed.
    ///
    /// - Returns:  The value returned by `body`.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func modifyExtras<R>(_ body: (inout Extras?) -> R) throws(Error) -> R {
        try ensureUnlocked()

        let result = body(&extras)

        extras = Self._normalized(extras)

        return result
    }

    /// Edits the descriptive information of this work in place.
    ///
    /// - Parameter body:   A closure that edits the information it is passed.
    ///
    /// - Returns:  The value returned by `body`.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func modifyInfo<R>(_ body: (inout Info) -> R) throws(Error) -> R {
        try ensureUnlocked()

        return body(&info)
    }

    /// Returns the name of the part at the given index.
    ///
    /// - Parameter index:  The zero-based index of the part.
    ///
    /// - Returns:  The name of the part at `index`.
    public func partName(at index: Int) -> String {
        content.body.partName(at: index)
    }

    /// Changes the display name of this work.
    ///
    /// - Parameter name:   The new display name. Its whitespace is normalized to a single line.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func rename(to name: String) throws(Error) {
        try ensureUnlocked()

        self.name = name.normalizingWhitespace()
    }

    /// Replaces the musical content of this work.
    ///
    /// Any realization’s patch table for a part not in `content` is dropped, as is any record in
    /// ``strandGenerations`` for a strand not in it, or that no longer suits it.
    ///
    /// - Parameter content:    The new ``Work/Content``.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked;
    ///             ``Work/Error/duplicatePartID(_:)`` if two of the parts in `content` share a
    ///             part ID; ``Work/Error/duplicateNoteID(_:)`` if two of its notes, in any
    ///             parts, share a note ID; ``Work/Error/unknownInstrumentID(_:)`` if one of its
    ///             instrument tables refers to an instrument not in ``instruments``.
    public mutating func replaceContent(with content: Content) throws(Error) {
        try ensureUnlocked()

        if let error = content.invariantError {
            throw error
        }

        if let instrumentID = content.firstUnknownInstrumentID(in: Set(instruments.keys)) {
            throw Error.unknownInstrumentID(instrumentID)
        }

        self.content = content
    }

    /// Changes how long a player of this work needs to change instruments partway through a part.
    ///
    /// - Parameter changeTime: The new time, or `nil` for ``defaultInstrumentChangeTime``.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func setInstrumentChangeTime(_ changeTime: PositiveDuration<WallDuration>?) throws(Error) {
        try ensureUnlocked()

        instrumentChangeTime = changeTime
    }

    /// Replaces how this work plays its ornaments, fermatas and caesuras.
    ///
    /// - Parameter rules:  The new rules, or `nil` for the built-in defaults. Empty rules are
    ///                     stored as `nil`.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func setInterpretationRules(_ rules: InterpretationRules?) throws(Error) {
        try ensureUnlocked()

        interpretationRules = Self._normalized(rules)
    }

    /// Changes the SMPTE timecode at which this work’s wall time zero falls.
    ///
    /// - Parameter smpteStartTime: The new SMPTE start time.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func setSMPTEStartTime(_ smpteStartTime: SMPTETime) throws(Error) {
        try ensureUnlocked()

        self.smpteStartTime = smpteStartTime
    }

    /// Changes the players this work is written for.
    ///
    /// - Parameter targetGrade:    The new target grade.
    ///
    /// - Throws:   ``Work/Error/workIsLocked`` if this work is locked.
    public mutating func setTargetGrade(_ targetGrade: Instrument.TargetGrade) throws(Error) {
        try ensureUnlocked()

        self.targetGrade = targetGrade
    }

    /// Returns the players a part is written for: its own ``Part/targetGrade``, else this
    /// work’s ``targetGrade``.
    ///
    /// - Parameter partID: The ID of the part.
    ///
    /// - Returns:  The target grade, or `nil` if no part has `partID`.
    public func targetGrade(for partID: PartID) -> Instrument.TargetGrade? {
        func partGrade(in body: some Body) -> Instrument.TargetGrade?? {
            body.parts.first { $0.partID == partID }.map(\.targetGrade)
        }

        guard let partGrade = partGrade(in: content.body)
        else { return nil }

        return partGrade ?? targetGrade
    }

    // MARK: Internal Type Methods

    //
    // Visibility is internal (not private) so `Work+Transform.swift` can reuse it to compute a
    // shared anchor over a targeted subset of parts, rather than recomputing this reduction
    // independently.
    //
    internal static func aggregatePitchRange<PitchType: PitchProtocol>(of parts: [Part<some TimeProtocol, PitchType>]) -> ClosedRange<PitchType>? {
        parts.reduce(nil) { acc, part in
            guard let partRange = part.pitchRange
            else { return acc }

            guard let acc
            else { return partRange }

            return min(acc.lowerBound, partRange.lowerBound)...max(acc.upperBound, partRange.upperBound)
        }
    }

    //
    // The time range spanned by the notes of `parts`: what `scoreTimeRange` and `wallTimeRange`
    // report.
    //
    internal static func aggregateTimeRange<TimeType: TimeProtocol>(of parts: [Part<TimeType, some PitchProtocol>]) -> ClosedRange<TimeType>? {
        parts.reduce(nil) { acc, part in
            guard let partRange = part.timeRange
            else { return acc }

            guard let acc
            else { return partRange }

            return min(acc.lowerBound, partRange.lowerBound)...max(acc.upperBound, partRange.upperBound)
        }
    }

    // MARK: Internal Instance Methods

    //
    // Called first by every public mutator, so a locked work is rejected before anything else is
    // checked and is left unchanged.
    //
    internal func ensureUnlocked() throws(Error) {
        guard !isLocked
        else { throw Error.workIsLocked }
    }

    // MARK: Private Type Methods

    private static func _normalized(_ extras: Extras?) -> Extras? {
        extras?.isEmpty ?? true ? nil : extras
    }

    private static func _normalized(_ rules: InterpretationRules?) -> InterpretationRules? {
        rules?.isEmpty ?? true ? nil : rules
    }
}

// MARK: - Codable

extension Work: Codable {

    // MARK: Public Initializers

    /// Creates a work by decoding from the provided decoder.
    ///
    /// - Parameter decoder:    The decoder to read from.
    ///
    /// - Throws:   `DecodingError` if the encoded data is invalid or corrupted;
    ///             otherwise, ``Work/Error/unsupportedVersion(_:)`` if the version is not
    ///             supported.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        //
        // Decoded directly into the backing storage, bypassing `content`'s locked-check setter —
        // decoding must always succeed, regardless of the decoded `isLocked` value.
        //
        self.unsafeContent = try container.decode(Content.self,
                                                  forKey: .content)

        self.extras = try Self._normalized(container.decodeIfPresent(Extras.self,
                                                                     forKey: .extras)?.normalizingNames())

        self.generation = try container.decodeIfPresent(Generation.self,
                                                        forKey: .generation)

        self.info = try container.decode(Info.self,
                                         forKey: .info)

        self.instrumentChangeTime = try container.decodeIfPresent(PositiveDuration<WallDuration>.self,
                                                                  forKey: .instrumentChangeTime)

        self.instruments = try Self._decodeInstruments(from: container)

        self.defaultInstrumentID = try container.decode(InstrumentID.self,
                                                        forKey: .defaultInstrumentID)

        self.interpretationRules = try Self._normalized(container.decodeIfPresent(InterpretationRules.self,
                                                                                  forKey: .interpretationRules))

        self.isLocked = try container.decode(Bool.self,
                                             forKey: .isLocked)

        self.name = try container.decode(String.self,
                                         forKey: .name).normalizingWhitespace()

        self.realizations = try container.decode([Realization].self,
                                                 forKey: .realizations)

        self.smpteStartTime = try Self._decodeSMPTEStartTime(from: container)

        self.strandGenerations = try container.decode([StrandGeneration].self,
                                                      forKey: .strandGenerations)

        self.targetGrade = try container.decode(Instrument.TargetGrade.self,
                                                forKey: .targetGrade)

        self.version = try container.decode(Int.self,
                                            forKey: .version)

        guard version == Self.currentVersion
        else { throw Error.unsupportedVersion(version) }

        self.workID = try container.decode(WorkID.self,
                                           forKey: .workID)

        try _validateDecodedReferences(in: container)
    }

    // MARK: Public Instance Methods

    /// Encodes this work into the provided encoder.
    ///
    /// - Parameter encoder:    The encoder to write to.
    ///
    /// - Throws:   `EncodingError` if the value cannot be encoded.
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)

        //
        // Maintain order:
        //
        try container.encode(workID,
                             forKey: .workID)

        try container.encode(version,
                             forKey: .version)

        try container.encode(isLocked,
                             forKey: .isLocked)

        try container.encode(name,
                             forKey: .name)

        try container.encode([smpteStartTime.frameRate.description, smpteStartTime.description],
                             forKey: .smpteStartTime)

        try container.encode(info,
                             forKey: .info)

        try container.encodeIfPresent(extras,
                                      forKey: .extras)

        try container.encodeIfPresent(generation,
                                      forKey: .generation)

        try container.encode(strandGenerations,
                             forKey: .strandGenerations)

        try container.encodeIfPresent(interpretationRules,
                                      forKey: .interpretationRules)

        try container.encode(targetGrade,
                             forKey: .targetGrade)

        try container.encodeIfPresent(instrumentChangeTime,
                                      forKey: .instrumentChangeTime)

        var instrumentPairs = container.nestedUnkeyedContainer(forKey: .instruments)

        for (instrumentID, instrument) in instruments.sorted(by: { $0.key < $1.key }) {
            var pair = instrumentPairs.nestedUnkeyedContainer()

            try pair.encode(instrumentID)
            try pair.encode(instrument)
        }

        try container.encode(defaultInstrumentID,
                             forKey: .defaultInstrumentID)

        try container.encode(realizations,
                             forKey: .realizations)

        try container.encode(content,
                             forKey: .content)
    }

    // MARK: Private Nested Types

    private enum CodingKeys: String, CodingKey {
        case content
        case defaultInstrumentID
        case extras
        case generation
        case info
        case instrumentChangeTime
        case instruments
        case interpretationRules
        case isLocked
        case name
        case realizations
        case smpteStartTime
        case strandGenerations
        case targetGrade
        case version
        case workID
    }

    // MARK: Private Type Methods

    //
    // Kept as an array of identity and definition pairs, in order of identity, so the encoded
    // form doesn't depend on dictionary order.
    //
    private static func _decodeInstruments(from container: KeyedDecodingContainer<CodingKeys>) throws -> [InstrumentID: Instrument] {
        var pairs = try container.nestedUnkeyedContainer(forKey: .instruments)
        var instruments: [InstrumentID: Instrument] = [:]

        while !pairs.isAtEnd {
            var pair = try pairs.nestedUnkeyedContainer()

            let instrumentID = try pair.decode(InstrumentID.self)
            let instrument = try pair.decode(Instrument.self)

            guard instruments.updateValue(instrument,
                                          forKey: instrumentID) == nil
            else { throw DecodingError.dataCorruptedError(forKey: .instruments,
                                                          in: container,
                                                          debugDescription: "Duplicate instrument ID: \(instrumentID.stringValue)") }
        }

        return instruments
    }

    //
    // Kept as a frame rate and timecode pair of strings, since `SMPTETime` isn't `Codable`.
    //
    private static func _decodeSMPTEStartTime(from container: KeyedDecodingContainer<CodingKeys>) throws -> SMPTETime {
        let strings = try container.decode([String].self,
                                           forKey: .smpteStartTime)

        guard strings.count == 2,
              let frameRate = SMPTEFrameRate(string: strings[0]),
              let startTime = SMPTETime(string: strings[1],
                                        frameRate: frameRate)
        else { throw DecodingError.dataCorruptedError(forKey: .smpteStartTime,
                                                      in: container,
                                                      debugDescription: "Invalid SMPTE start time: \(strings)") }

        return startTime
    }

    // MARK: Private Instance Methods

    //
    // Decoding is strict: a work that saved its parts, instruments and realizations consistently
    // decodes them unchanged, so anything else is corruption rather than something to repair.
    //
    private func _validateDecodedReferences(in container: KeyedDecodingContainer<CodingKeys>) throws {
        if let error = content.invariantError {
            throw DecodingError.dataCorruptedError(forKey: .content,
                                                   in: container,
                                                   debugDescription: error.message)
        }

        let partIDSet = Set(partIDs)

        if let error = Self.firstRealizationError(in: realizations) {
            throw DecodingError.dataCorruptedError(forKey: .realizations,
                                                   in: container,
                                                   debugDescription: error.message)
        }

        for realization in realizations {
            guard let partID = realization.partTables.keys.first(where: { !partIDSet.contains($0) })
            else { continue }

            throw DecodingError.dataCorruptedError(forKey: .realizations,
                                                   in: container,
                                                   debugDescription: "Patch table for unknown part: \(partID.stringValue)")
        }

        let instrumentIDs = Set(instruments.keys)

        guard !instrumentIDs.isEmpty
        else { throw DecodingError.dataCorruptedError(forKey: .instruments,
                                                      in: container,
                                                      debugDescription: "No instruments") }

        guard instrumentIDs.contains(defaultInstrumentID)
        else { throw DecodingError.dataCorruptedError(forKey: .defaultInstrumentID,
                                                      in: container,
                                                      debugDescription: "Unknown default instrument: \(defaultInstrumentID.stringValue)") }

        if let instrumentID = content.firstUnknownInstrumentID(in: instrumentIDs) {
            throw DecodingError.dataCorruptedError(forKey: .content,
                                                   in: container,
                                                   debugDescription: "Instrument table refers to unknown instrument: \(instrumentID.stringValue)")
        }

        if let instrumentID = Self.firstUnknownInstrumentID(in: realizations, among: instrumentIDs) {
            throw DecodingError.dataCorruptedError(forKey: .realizations,
                                                   in: container,
                                                   debugDescription: "Patch assignment for unknown instrument: \(instrumentID.stringValue)")
        }

        var strandIDs = Set(content.body.strandIDs)

        for record in strandGenerations {
            guard strandIDs.remove(record.strandID) != nil,
                  record.suits(timeBasis: timeBasis,
                               pitchNotation: pitchNotation)
            else { throw DecodingError.dataCorruptedError(forKey: .strandGenerations,
                                                          in: container,
                                                          debugDescription: "Invalid record for strand: \(record.strandID.stringValue)") }
        }
    }
}

// MARK: - Comparable

extension Work: Comparable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether the left work compares less than the right.
    ///
    /// - Parameter lhs:    The left-hand work.
    /// - Parameter rhs:    The right-hand work.
    ///
    /// - Returns:  `true` if `lhs` precedes `rhs` when ordered by name then work ID.
    public static func < (lhs: Self,
                          rhs: Self) -> Bool {
        (lhs.name, lhs.workID) < (rhs.name, rhs.workID)
    }
}

// MARK: - Equatable

extension Work: Equatable {

    // MARK: Public Type Methods

    /// Returns a Boolean value indicating whether two works are equal.
    ///
    /// - Parameter lhs:    The left-hand work.
    /// - Parameter rhs:    The right-hand work.
    ///
    /// - Returns:  `true` if both works have the same name and work ID.
    public static func == (lhs: Self,
                           rhs: Self) -> Bool {
        (lhs.name, lhs.workID) == (rhs.name, rhs.workID)
    }
}

// MARK: - Sendable

extension Work: Sendable {
}

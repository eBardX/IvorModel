// © 2026 John Gary Pusey (see LICENSE.md)

internal import IvorTuning

extension Work {

    // MARK: Public Instance Methods

    /// Moves the notes of this work that `scope` takes by whole octaves, leaving its keys where
    /// they are.
    ///
    /// An octave is a perfect octave in standard pitch, a ratio of 2 in absolute pitch, and in
    /// keyboard pitch one period of `context`’s keyboard layout (its `keysPerPeriod` keys), which
    /// sounds an octave only where the layout’s period is one. This is the move a range issue’s
    /// ``PlayabilityIssue/octaveShift`` suggests.
    ///
    /// - Parameter octaves:    The number of octaves, positive for up and negative for down.
    ///                         Zero changes nothing.
    /// - Parameter context:    The dependencies for keyboard pitch: its keyboard layout.
    ///                         Defaults to ``ConvertContext/default``.
    /// - Parameter scope:      The notes to move.
    ///
    /// - Throws:   ``Work/Error/missingKeyboardLayout`` for a keyboard-pitch work if `context`
    ///             has no keyboard layout; otherwise whatever transposing the notes throws (see
    ///             ``Work/transpose(by:movesKeys:alsoCarry:scope:)-(DirectedInterval<Interval>,_,_,_)``).
    public mutating func transpose(byOctaves octaves: Int,
                                   context: ConvertContext = .default,
                                   scope: Scope) throws(Error) {
        guard octaves != 0
        else { return }

        let direction: PitchDirection = octaves > 0 ? .ascending : .descending

        switch pitchNotation {
        case .absolute:
            try _repeat(octaves.magnitude) { work throws(Error) in
                try work.transpose(by: DirectedInterval(interval: Ratio.octave,
                                                        direction: direction),
                                   movesKeys: false,
                                   scope: scope)
            }

        case .keyboard:
            guard let layout = context.keyboardLayout
            else { throw .missingKeyboardLayout }

            let (keys, overflow) = UInt(layout.keysPerPeriod).multipliedReportingOverflow(by: octaves.magnitude)

            guard !overflow,
                  let distance = NoteDistance(uintValue: keys)
            else {
                try ensureUnlocked()
                try Self._failTransposing(content.body, scope: scope)

                return
            }

            try transpose(by: DirectedInterval(interval: distance,
                                               direction: direction),
                          movesKeys: false,
                          scope: scope)

        case .standard:
            try _repeat(octaves.magnitude) { work throws(Error) in
                try work.transpose(by: DirectedInterval(interval: Interval.perfect8,
                                                        direction: direction),
                                   movesKeys: false,
                                   scope: scope)
            }
        }
    }

    // MARK: Internal Type Methods

    //
    // How a pitch of each kind moves by whole octaves, as `transpose(byOctaves:context:scope:)`
    // moves it: `nil` for the move if the pitch would leave its kind's range, and `nil` overall
    // for keyboard pitch without a layout.
    //
    internal static func octaveMover<PitchType: PitchProtocol>(for type: PitchType.Type,
                                                               context: ConvertContext) -> ((PitchType, Int) -> PitchType?)? {
        if PitchType.self == Frequency.self {
            return { pitch, octaves in
                _repeated(pitch as? Frequency, abs(octaves)) {
                    $0.transposed(by: DirectedInterval(interval: Ratio.octave,
                                                       direction: _direction(octaves)))
                } as? PitchType
            }
        }

        if PitchType.self == NoteNumber.self {
            guard let keysPerPeriod = context.keyboardLayout?.keysPerPeriod,
                  let period = NoteDistance(uintValue: UInt(keysPerPeriod))
            else { return nil }

            return { pitch, octaves in
                _repeated(pitch as? NoteNumber, abs(octaves)) {
                    $0.transposed(by: DirectedInterval(interval: period,
                                                       direction: _direction(octaves)))
                } as? PitchType
            }
        }

        return { pitch, octaves in
            _repeated(pitch as? Pitch, abs(octaves)) {
                $0.transposed(by: DirectedInterval(interval: Interval.perfect8,
                                                   direction: _direction(octaves)))
            } as? PitchType
        }
    }

    // MARK: Private Type Methods

    private static func _direction(_ octaves: Int) -> PitchDirection {
        octaves > 0 ? .ascending : .descending
    }

    //
    // Fails as transposing the scope's notes would, for a distance wider than the keyboard: it's
    // too large for a `NoteDistance`, and no note can move by it. Without notes to move, there's
    // nothing to fail.
    //
    private static func _failTransposing<WorkBody: Body>(_ body: WorkBody,
                                                         scope: Scope) throws(Error) {
        typealias PartType = Part<WorkBody.TimeType, WorkBody.PitchType>

        var body = body

        try transform(&body,
                      resolution: scope.resolved(in: body),
                      kind: .transpose) { (part: inout PartType, selection) throws(PartType.Error) in
            try part.applying(part.carryPlan(for: selection,
                                             applyTo: [],
                                             alsoCarry: [])) { table, noteIDs throws(PartType.NoteFailure) in
                guard let note = table.first(where: { noteIDs?.contains($0.noteID) ?? true })
                else { return }

                throw .transposeFailure(note.attack, note.duration, note.startPitch, note.endPitch)
            }
        }
    }

    //
    // `pitch` moved `count` times by `step`, or `nil` if any move fails.
    //
    private static func _repeated<PitchType>(_ pitch: PitchType?,
                                             _ count: Int,
                                             _ step: (PitchType) -> PitchType?) -> PitchType? {
        var moved = pitch

        for _ in 0..<count {
            moved = moved.flatMap(step)
        }

        return moved
    }

    // MARK: Private Instance Methods

    //
    // Applies `step` to this work `count` times. All or nothing: a thrown error abandons the
    // local copy, so the steps before it change nothing.
    //
    private mutating func _repeat(_ count: UInt,
                                  _ step: (inout Self) throws(Error) -> Void) throws(Error) {
        var work = self

        for _ in 0..<count {
            try step(&work)
        }

        self = work
    }
}

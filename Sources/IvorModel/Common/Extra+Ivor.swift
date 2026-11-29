// © 2026 John Gary Pusey (see LICENSE.md)

public import XestiTools

// The names of every `Extra` Ivor attaches to the model — a note, a dynamic, pan, or tempo map
// entry, an instrument, meter or key table entry, a part, or the work itself — gathered
// in one place so that a name is never claimed twice. Each one’s documentation says which
// entries it’s attached to, and what its payload holds.
extension Extra {

    // MARK: Public Type Properties

    /// An accent articulation mark on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let accent = Self(name: "accent")

    /// The literal text of an articulation, ornament, or technical mark
    /// that falls outside this vocabulary’s closed Tier 1 names (e.g.
    /// `"staccatissimo"`, `"spiccato"`), attached to a ``NoteTable`` note.
    /// Payload: a single `.string`.
    public static let articulation = Self(name: "articulation")

    /// The exact key velocity (0–127, MIDI-style scale) a ``NoteTable`` note
    /// is attacked with, as its source recorded it: a MIDI note-on velocity,
    /// a MusicXML note’s `dynamics` attribute, or a JohnnySonic note’s
    /// volume. It belongs to the note, so it travels with it through every
    /// transform; playback and export use it in place of the velocity
    /// derived from the ``DynamicMap`` level at the attack. Its counterpart
    /// at the note’s end is ``releaseVelocity``. Payload: a single `.int`.
    public static let attackVelocity = Self(name: "attackVelocity")

    /// A breath-mark articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let breathMark = Self(name: "breathMark")

    /// A down-bow articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let downBow = Self(name: "downBow")

    /// The literal text of a dynamics mark that falls outside ``Dynamic``’s
    /// ten named levels (e.g. `"sfz"`, `"rfz"`), attached to a ``DynamicMap``
    /// entry inserted at the previously-held level so the mark isn’t
    /// silently dropped. Payload: a single `.string`.
    public static let dynamicMark = Self(name: "dynamicMark")

    /// The clef of the staff a ``Strand`` is written on, for the exporters that write staves
    /// (see ``exportStaff``): one of `"treble"`, `"bass"`, `"alto"`, `"tenor"`, `"treble8vb"`,
    /// `"percussion"`. The first strand on a staff that has one gives the staff its clef. The
    /// model stores it and never reads it. Payload: a single `.string`.
    public static let exportClef = Self(name: "exportClef")

    /// The staff, within its part and counting from 1, a ``Strand`` is written on, for the
    /// exporters that write staves; strands with the same number share a staff, as voices.
    /// Without it, an exporter works the layout out. The model stores it and never reads it.
    /// Payload: a single `.int`.
    public static let exportStaff = Self(name: "exportStaff")

    /// The voice, within its staff and counting from 1, a ``NoteTable`` note was written in,
    /// kept from import so that export can write the voices back as they were. The model stores
    /// it and never reads it. Payload: a single `.int`.
    public static let exportVoice = Self(name: "exportVoice")

    /// The MIDI Expression Controller value (Control Change 11, 0–127) in
    /// effect at a ``DynamicMap`` entry, layered on top of note-on velocity.
    /// Payload: a single `.int`.
    public static let expressionValue = Self(name: "expressionValue")

    /// The literal fingering text (e.g. `"1"`, `"2-3"`) on a ``NoteTable``
    /// note. Payload: a single `.string`.
    public static let fingering = Self(name: "fingering")

    /// A harmonic articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let harmonic = Self(name: "harmonic")

    /// The abbreviated form of ``instrumentName`` (e.g. `"Fl. 1"`), attached
    /// to an ``InstrumentTable`` entry. Payload: a single `.string`, which
    /// whoever creates the entry normalizes with `normalizingWhitespace()`.
    public static let instrumentAbbreviation = Self(name: "instrumentAbbreviation")

    /// The human-readable name of the instrument in effect from an
    /// ``InstrumentTable`` entry (e.g. `"Flauto 1"`, `"Cl 1 (in A)"`), as
    /// distinct from the playback ``Instrument`` designation. Payload: a
    /// single `.string`, which whoever creates the entry normalizes with
    /// `normalizingWhitespace()`.
    public static let instrumentName = Self(name: "instrumentName")

    /// A marcato articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let marcato = Self(name: "marcato")

    /// The display symbol of a ``MeterTable`` entry’s meter: `"common"` for C (common time,
    /// 4/4) or `"cut"` for ¢ (cut time, 2/2). It’s for display only, and never part of the
    /// ``Meter`` itself. Payload: a single `.string`.
    public static let meterSymbol = Self(name: "meterSymbol")

    /// The MIDI bank number in effect for an ``InstrumentTable`` entry, as the
    /// combined 14-bit Bank Select value (Control Change 0 MSB × 128 +
    /// Control Change 32 LSB), 0–16,383 — the value sent, and the same
    /// numbering as ``Patch/Kind/custom(program:bank:name:)``. (MusicXML’s
    /// `<midi-bank>` numbers banks from 1, so it is converted on import and
    /// export.) Payload: a single `.int`.
    public static let midiBank = Self(name: "midiBank")

    /// The MIDI channel (1–16) a part plays on. Every format Ivor reads
    /// gives a part one channel, so it’s attached to the part itself, in
    /// ``Part/extras``. Payload: a single `.int`.
    public static let midiChannel = Self(name: "midiChannel")

    /// The MIDI Polyphonic Key Pressure (Control Change-adjacent channel
    /// message, 0–127) peak value on a ``NoteTable`` note. Payload: a
    /// single `.int`.
    public static let midiKeyPressure = Self(name: "midiKeyPressure")

    /// The combined 14-bit MIDI pan value (Control Change 10 MSB and
    /// Control Change 42 LSB, 0–16,383) in effect for a ``PanMap`` entry.
    /// Payload: a single `.int`.
    public static let midiPan = Self(name: "midiPan")

    /// The General MIDI program number (1–128) in effect for an
    /// ``InstrumentTable`` entry, matching the 1-based convention both
    /// MusicXML’s `<midi-program>` and ABC 2.1’s `%%MIDI voice
    /// instrument=` directive use. Payload: a single `.int`.
    public static let midiProgram = Self(name: "midiProgram")

    /// The SMPTE time division of a Standard MIDI File whose event times are
    /// measured in frames rather than beats. It describes the whole file, so
    /// it’s attached to the work itself, in ``Work/extras``, whatever the
    /// work’s time basis. Payload: a `.string` holding the frame rate (a
    /// `SMPTEFrameRate` description, such as `"25"` or `"29.97DF"`), then an
    /// `.int` holding the number of ticks per frame.
    public static let midiTimeCode = Self(name: "midiTimeCode")

    /// The two MIDI time signature meta event fields that don’t describe the meter itself,
    /// attached to the ``MeterTable`` entry the event became: the MIDI clocks per metronome click,
    /// then the number of notated 32nd notes in a MIDI quarter note (24 clocks). It never affects
    /// timing. Payload: two `.int`s, in that order.
    public static let midiTimeSignature = Self(name: "midiTimeSignature")

    /// The MIDI note number (1–128, MusicXML’s 1-based convention) an
    /// unpitched ``InstrumentTable`` entry plays, as MusicXML’s
    /// `<midi-instrument><midi-unpitched>` declares it. Payload: a single
    /// `.int`.
    public static let midiUnpitched = Self(name: "midiUnpitched")

    /// The MIDI Channel Volume (Control Change 7) in effect for an
    /// ``InstrumentTable`` entry, on MusicXML’s 0–100 percent scale. Payload:
    /// a single `.double`.
    public static let midiVolume = Self(name: "midiVolume")

    /// A flag on a ``NoteTable`` note of a rendered work (see ``Work/rendered(options:)``) that
    /// its written note’s ornamentation made on a pitch other than the written one: a grace
    /// note, or a trill’s, mordent’s or two-note tremolo’s partner pitch. Every piece on the
    /// main pitch — a trill’s returns, a repeated tremolo’s strokes — has none, nor does a
    /// rolled chord’s tone. Bare flag, no payload.
    public static let ornamentNote = Self(name: "ornamentNote")

    /// A pizzicato articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let pizzicato = Self(name: "pizzicato")

    /// The duration (in whole notes) of a JohnnySonic tempo ramp, attached
    /// to the ``TempoMap`` entry at the ramp’s start. Payload: a single
    /// `.double`.
    public static let rampDuration = Self(name: "rampDuration")

    /// The ending tempo of a JohnnySonic tempo ramp, in JohnnySonic’s own
    /// quarter notes per minute, attached to the ``TempoMap`` entry at the
    /// ramp’s start. Payload: a single `.double`.
    public static let rampEndTempo = Self(name: "rampEndTempo")

    /// The starting tempo of a JohnnySonic tempo ramp, in JohnnySonic’s own
    /// quarter notes per minute, attached to the ``TempoMap`` entry at the
    /// ramp’s start. Payload: a single `.double`.
    public static let rampStartTempo = Self(name: "rampStartTempo")

    /// The exact key velocity (1–127, MIDI-style scale) a ``NoteTable`` note
    /// is released with, as its source recorded it: a MIDI note-off velocity
    /// or a MusicXML note’s `end-dynamics` attribute. It’s left out when the
    /// source didn’t measure one — for MIDI, a note-off velocity of 0 or 64,
    /// the value MIDI prescribes for a device that doesn’t sense release
    /// velocity. It belongs to the note, so it travels with it through every
    /// transform. Its counterpart at the note’s start is ``attackVelocity``.
    /// Payload: a single `.int`.
    public static let releaseVelocity = Self(name: "releaseVelocity")

    /// A marker that a ``NoteTable`` note ends a slur. When the originating
    /// format can express overlapping/crossing slurs (MusicXML, Guido),
    /// payload is a single `.string` id matching the corresponding
    /// ``slurStart``; when it can’t (ABC, always well-nested), this is a
    /// bare flag instead.
    public static let slurEnd = Self(name: "slurEnd")

    /// A marker that a ``NoteTable`` note starts a slur. When the
    /// originating format can express overlapping/crossing slurs (MusicXML,
    /// Guido), payload is a single `.string` id matching the corresponding
    /// ``slurEnd``; when it can’t (ABC, always well-nested), this is a bare
    /// flag instead.
    public static let slurStart = Self(name: "slurStart")

    /// A staccato articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let staccato = Self(name: "staccato")

    /// The literal human-readable tempo text (e.g. `"Allegro"`) from an ABC
    /// `Q:` field or a Guido `\tempo` tag, attached to a ``TempoMap`` entry.
    /// Payload: a single `.string`.
    public static let tempoText = Self(name: "tempoText")

    /// A tenuto articulation on a ``NoteTable`` note. Bare flag, no payload.
    public static let tenuto = Self(name: "tenuto")

    /// A turn ornament on a ``NoteTable`` note. Bare flag, no payload.
    public static let turn = Self(name: "turn")

    /// An up-bow articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let upBow = Self(name: "upBow")
}

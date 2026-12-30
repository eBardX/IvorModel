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
    /// entry inserted at the previously held level so the mark isn’t
    /// silently dropped. Payload: a single `.string`.
    public static let dynamicMark = Self(name: "dynamicMark")

    /// The words a gradual change of level is written with (e.g. `"cresc."`, `"poco dim."`),
    /// attached to the ``DynamicMap`` entry it starts from. Without it, an exporter writes the
    /// change as a hairpin. The model stores it and never reads it. Payload: a single `.string`.
    public static let dynamicWords = Self(name: "dynamicWords")

    /// How a ``NoteTable`` note is beamed, kept from import where the source’s beams differ from
    /// those an exporter would work out, so that export can write them back. Payload: one to eight
    /// `.string`s, what each of its beams does there, the eighths’ first: `"begin"`,
    /// `"continue"`, `"end"`, `"forwardHook"` or `"backwardHook"`. A lone `"single"` is a note
    /// written with flags, joined to no other. Every note of a chord has the same.
    ///
    /// The notes from a `"begin"` to the next `"end"` make one group. An exporter ignores a group
    /// that no longer fits its notes, as after an edit. The model stores it and never reads it.
    public static let exportBeam = Self(name: "exportBeam")

    /// The clef of the staff a ``Strand`` is written on, for the exporters that write staves
    /// (see ``exportStaff``): one of `"treble"`, `"bass"`, `"alto"`, `"tenor"`, `"treble8vb"`,
    /// `"percussion"`. The first strand on a staff that has one gives the staff its clef. The
    /// model reads it only to tell written pitch (see ``Work/WrittenPitchMap``). Payload: a
    /// single `.string`.
    public static let exportClef = Self(name: "exportClef")

    /// The staff, within its part and counting from 1, a ``Strand`` is written on, for the
    /// exporters that write staves; strands with the same number share a staff, as voices.
    /// Without it, an exporter works the layout out. The model reads it only to find the clef
    /// of a strand with none of its own (see ``exportClef``). Payload: a single `.int`.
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

    /// A harmonic on a ``NoteTable`` note, which keeps the pitch it’s written at. On a harp that’s
    /// its string’s, and the harmonic sounds an octave higher (see
    /// ``RenderingOptions/soundsHarpHarmonics``); other instruments’ are played as written. Bare
    /// flag, no payload.
    public static let harmonic = Self(name: "harmonic")

    /// How long a ``NoteTable`` note of a rendered work is held, in seconds from its attack, when
    /// it then rings on to its release as a harp’s string does (see
    /// ``RenderingOptions/letsHarpStringsRing``). It’s for showing the two apart: playback never
    /// reads it. A note that doesn’t ring on has none. Payload: a single `.double`.
    public static let heldSeconds = Self(name: "heldSeconds")

    /// A marcato articulation on a ``NoteTable`` note. Bare flag, no
    /// payload.
    public static let marcato = Self(name: "marcato")

    /// The display symbol of a ``MeterTable`` entry’s meter: `"common"` for C (common time,
    /// 4/4) or `"cut"` for ¢ (cut time, 2/2). It’s for display only, and never part of the
    /// `Meter` itself. Payload: a single `.string`.
    public static let meterSymbol = Self(name: "meterSymbol")

    /// The MIDI channel (1–16) a part plays on. Every format Ivor reads
    /// gives a part one channel, so it’s attached to the part itself, in
    /// ``Part/extras``. Payload: a single `.int`.
    public static let midiChannel = Self(name: "midiChannel")

    /// The MIDI Polyphonic Key Pressure (channel message, 0–127) peak value
    /// on a ``NoteTable`` note. Payload: a single `.int`.
    public static let midiKeyPressure = Self(name: "midiKeyPressure")

    /// The combined 14-bit MIDI pan value (Control Change 10 MSB and
    /// Control Change 42 LSB, 0–16,383) in effect for a ``PanMap`` entry.
    /// Payload: a single `.int`.
    public static let midiPan = Self(name: "midiPan")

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

    /// A bracket saying that a ``NoteTable`` note is struck together with others rather than
    /// rolled: MusicXML’s `<non-arpeggiate>`, but on every note under the bracket rather than its
    /// ends. Notes of one part, in any of its strands, that share an attack and a number are one
    /// bracket. It keeps a harp chord from being lightly rolled (see
    /// ``RenderingOptions/rollsHarpChords``). Payload: a single `.int`, the bracket’s number,
    /// numbered along with the part’s arpeggio groups (see ``Part/unusedArpeggioGroup``).
    public static let nonArpeggio = Self(name: "nonArpeggio")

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
    /// to the `TempoMap` entry at the ramp’s start. Payload: a single
    /// `.double`.
    public static let rampDuration = Self(name: "rampDuration")

    /// The ending tempo of a JohnnySonic tempo ramp, in JohnnySonic’s own
    /// quarter notes per minute, attached to the `TempoMap` entry at the
    /// ramp’s start. Payload: a single `.double`.
    public static let rampEndTempo = Self(name: "rampEndTempo")

    /// The starting tempo of a JohnnySonic tempo ramp, in JohnnySonic’s own
    /// quarter notes per minute, attached to the `TempoMap` entry at the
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
    /// `Q:` field or a Guido `\tempo` tag, attached to a `TempoMap` entry.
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

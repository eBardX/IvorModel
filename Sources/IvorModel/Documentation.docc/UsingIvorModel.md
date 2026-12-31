# Using IvorModel

Build, transform, convert, and analyze musical works, and generate new ones
from templates.

## Overview

IvorModel organizes music as a hierarchy of value types:

```
Project
├─ works:       [Work]
│  ├─ content:      Work.Content       // parts and a key table, plus a tempo map and meter table in score time
│  │  └─ [Part]                       // a performer
│  │     ├─ strands:         [Strand]    // one line each, in score order
│  │     │  ├─ noteTable:       NoteTable
│  │     │  ├─ dynamicMap:      DynamicMap?        // its own, in place of the part’s
│  │     │  ├─ instrumentTable: InstrumentTable?   // its own, in place of the part’s
│  │     │  └─ balance:         Int                // dB over the dynamics it follows
│  │     ├─ dynamicMap:      DynamicMap
│  │     ├─ instrumentTable: InstrumentTable
│  │     ├─ panMap:          PanMap
│  │     ├─ pedals:          [Pedal: PedalTable]
│  │     ├─ harpPedals:      HarpPedalTable  // a pedal harp’s settings
│  │     ├─ harpMuffles:     HarpMuffleTable // the strings a harpist damps
│  │     ├─ markTable:       MarkTable   // fermatas not on a note, caesuras
│  │     ├─ interpretationRules: InterpretationRules?
│  │     ├─ targetGrade:     Instrument.TargetGrade?   // its players, over the work’s
│  │     └─ players:         Players                   // how many of them
│  ├─ interpretationRules: InterpretationRules?   // how ornaments play by default
│  ├─ targetGrade:  Instrument.TargetGrade         // professional or amateur players
│  ├─ instrumentChangeTime: PositiveDuration<WallDuration>?   // to change instruments
│  ├─ info:         Work.Info          // titles, credits, rights, remarks
│  ├─ instruments:  [InstrumentID: Instrument]    // the definitions the tables refer to
│  ├─ defaultInstrumentID: InstrumentID           // what plays where a table has a gap
│  └─ realizations: [Realization]      // how instruments sound when played
├─ templates:   [Template]                    // analyses that generate new works
└─ instruments: [InstrumentID: Instrument]    // the user’s own definitions, for adding to works
```

Every work chooses a **time basis** and a **pitch notation**, from
[IvorTiming](https://github.com/eBardX/IvorTiming) and
[IvorTuning](https://github.com/eBardX/IvorTuning): times are metrical
(`ScoreTime`, counted in whole notes, so a quarter note is 1/4) or in seconds
(`WallTime`), and pitches are standard pitches (`Pitch`), frequencies
(`Frequency`), or MIDI note numbers (`NoteNumber`). The generic types —
``Part``, ``NoteTable``, ``NoteEvent``, the parameter maps, and the instrument
table — take those as their type parameters, so a `Part<ScoreTime, Pitch>` holds
notes in whole notes and standard pitch.

## Works

A ``Work`` holds its parts as ``Work/Content``, which keeps a ``Work/Body`` of
the work’s concrete time and pitch types: one of six, one for each combination of
time basis and pitch notation. Read it through ``Work/Content/body`` with a
generic function, or through ``Work/Content/cases`` to handle each combination
in its own way. Every body carries the work’s ``KeyTable`` (see [Keys](#Keys)),
and a score-time body also carries its `TempoMap` and its ``MeterTable`` (see
[Meters](#Meters)).

```swift
var work = Work(name: "Etude",
                content: .empty(timeBasis: .score, pitchNotation: .standard))
```

A work reports its ``Work/timeBasis``, ``Work/pitchNotation``,
``Work/partCount``, ``Work/noteCount``, and the time and pitch range its notes
span. It also has:

- a ``Work/Info``: its title, subtitles, alternate titles, dedication, credits
  (``Credit``), rights notices (``RightsNotice``), and remarks (``Remark``),
  edited with ``Work/modifyInfo(_:)``;
- an SMPTE start time, the timecode at which its wall time zero falls;
- ``Work/extras``: format-specific data about the work as a whole, such as the
  ``XestiTools/Extra/midiTimeCode`` of the Standard MIDI File it came from, edited with
  ``Work/modifyExtras(_:)``;
- its ``Work/realizations``; and
- a ``Work/Generation`` record, if it was generated from templates, and
  ``Work/strandGenerations``, a record for each strand that was generated into it.

Every work, part, strand, note, map entry, instrument definition, realization,
and template has a unique identity — ``WorkID``, ``PartID``, ``StrandID``,
``NoteID``, ``EntryID``, ``InstrumentID``, ``RealizationID``, and ``TemplateID``
— that keeps addressing it while the model changes. Methods that copy something,
such as ``Work/duplicated()``, give the copy a fresh identity.

**Locking.** A locked work can’t be changed: every method that would change its
content, info, extras, name, start time, target grade, instruments, or
interpretation rules throws ``Work/Error/workIsLocked``, and a project refuses to
remove it. Its realizations can still be edited, methods
that return a new work are always permitted, and ``Work/isLocked`` itself can
always be set.

## Parts

A ``Part`` is a performer’s music: one or more strands of notes (see below), two
parameter maps, an instrument table, its pedal tables, and harp pedal and muffle tables, plus ``Part/extras``
for format-specific data about the part as a whole, such as the
``XestiTools/Extra/midiChannel`` it came from. A work’s parts all share its time and pitch
types, so reading or editing one means naming its concrete type:

```swift
let melody = try work.addPart(name: "Melody")

try work.modifyPart(melody, as: Part<ScoreTime, Pitch>.self) { part in
    part.modifyStrand(part.strandIDs[0]) { strand in
        strand.noteTable.insert(attack: 0, duration: .quarter, pitch: .c4)
    }
}

let part = work.part(melody, as: Part<ScoreTime, Pitch>.self)
```

Both return `nil` when no part has the ID, or when the type doesn’t match the
work’s content. ``Work/addPart(name:)``, ``Work/duplicatePart(_:)``,
``Work/removePart(_:)``, ``Work/renamePart(_:to:)``, and
``Work/shiftPart(_:to:)`` edit the list of parts, and ``Work/partIDs`` lists
them in order. ``Work/modifyTempoMap(_:)`` and ``Work/modifyMeterTable(_:)``
edit a score-time work’s tempo map and meter table.
``Work/modifyScoreKeyTable(_:)`` and ``Work/modifyWallKeyTable(_:)`` edit the
key table of a score-time or a wall-time work.

## Strands

A part’s notes are in its ``Strand``s: one line each, such as a piano’s two
hands, listed in score order (top to bottom). A part always has at least one.
A strand has a ``StrandID``, a name, a note table, a balance, and extras, and
may have its own instrument table or dynamic map in place of the part’s. Its
``Strand/balance`` is a gain in decibels over whichever dynamic map it follows,
so one hand of a piano can stand out while both hands share the part’s
hairpins. Its notes keep their IDs as they move between strands.

The work edits strands, and every edit fails on a locked work and throws for
an ID it doesn’t have:

- **Strands:** ``Work/addStrand(named:to:)``, ``Work/removeStrand(_:)`` (never
  a part’s last), ``Work/renameStrand(_:to:)``, ``Work/shiftStrand(_:to:)``,
  ``Work/setBalance(_:ofStrand:)``, ``Work/setExtras(_:ofStrand:)``, and
  ``Work/removeEmptyStrands(scope:)``.
- **Own tables:** ``Work/giveOwnDynamicMap(to:)`` and
  ``Work/giveOwnInstrumentTable(to:)`` start a strand’s own as a copy of the
  part’s; ``Work/removeOwnDynamicMap(from:)`` and
  ``Work/removeOwnInstrumentTable(from:)`` go back to the part’s.
- **Notes:** ``Work/moveNotes(_:to:)`` keeps their IDs, ``Work/copyNotes(_:to:)``
  gives new ones, ``Work/copyNotes(_:from:to:)`` copies them from another work (or
  an earlier snapshot of this one), and ``Work/removeNotes(_:)`` removes them.
  Notes take on the instrument and dynamics of the strand they land in.
- **Notes into new parts or strands:**
  ``Work/copyNotesToNewParts(_:from:movedBy:)-(_,_,DirectedDuration<ScoreDuration>)``
  copies notes of any work into new parts, which bring the instruments, dynamics,
  pedals and other part tables in force while the notes sound.
  ``Work/copyNotes(_:from:toNewStrandsOf:keepingInstrumentAndDynamics:movedBy:)-(_,_,_,_,DirectedDuration<ScoreDuration>)``
  copies them into new strands of a part, whose instrument and dynamics they
  follow unless told to keep their own. Both move the copies, and return a
  ``Work/CopiedNotes`` with the new IDs.
- **The work’s tables:**
  ``Work/copyTables(_:spanning:from:movedBy:)-(_,_,_,DirectedDuration<ScoreDuration>)``
  brings the tempo, meter or keys that another work has while some of its notes
  sound, for copies of them to play in. They change every part there, and this
  work’s own resume afterward.
  ``Work/copyableTables(spanning:from:movedBy:)-(_,_,DirectedDuration<ScoreDuration>)``
  tells which of them would change anything.
- **Reshaping:** ``Work/splitStrand(_:scope:)``, ``Work/mergeStrands(_:)``,
  ``Work/extractStrand(_:)`` (to a new part), and ``Work/joinParts(_:)`` (parts
  into one, as strands).

A part can also find its notes: ``Part/attackingIn(_:)`` (attacked within a
time range), ``Part/soundingIn(_:)`` (sounding at any point within it), and
``Part/pitchIn(_:)`` (with a pitch in a range) each return a set of note IDs.

## Notes

A ``NoteTable`` keeps a strand’s notes sorted by time and pitch. Each note has an
attack time, a duration, and a pitch; a note can also glide from a start pitch
to an end pitch, and carry `Extras`: format-specific data about the note, such
as its attack velocity:

```swift
var table = NoteTable<ScoreTime, Pitch>()

let noteID = table.insert(attack: 0, duration: .half, pitch: .c4)

table.insert(attack: 1, duration: .half, startPitch: .c4, endPitch: .g4)   // a glide
table.moveAttack(noteID: noteID, to: ScoreTime(plain: "1/4")!)
table.remove(noteID: noteID)
```

`moveAttack`, `moveDuration`, `movePitchStart`, `movePitchEnd`,
`updateExtras`, `updateOrnamentation`, and `remove` take the note’s ``NoteID``
and return whether it named a note. A note table is also a collection of
``NoteTable/Note`` snapshots, each with its attack, release, duration, pitches,
extras, ornamentation, and ID.

A note can also carry ``NoteTable/Ornamentation``: grace figures before and
after it, a trill, mordent, or tremolo, an arpeggio, and a fermata. Pass it to
`insert(…ornamentation:)` or `updateOrnamentation(noteID:ornamentation:)`.
These, and `movePitchStart`, throw
``NoteTable/Error/partnerOnWrongSide(_:_:_:_:)`` rather than leave an
ornament’s written partner on the wrong side of the note’s start pitch.

Transforms carry ornamentation with its note: transposing and inverting map
grace and written partner pitches (an inversion also moves a step partner to
the other side), augmenting and diminishing scale written lengths, and
reversing turns a figure before the note into a figure after it. Converting
between score and wall time converts written lengths at the tempo where they
start. Tones of one part, in any of its strands, that share an attack and an
``ArpeggioGroup`` roll as one; ``Part/unusedArpeggioGroup`` gives a group for a
new roll. A roll never spans parts, so a duplicated part keeps its groups.

``NoteTable/extractNoteEvents()`` slices the notes into a sequence of
``NoteEvent`` values: each a set of pitches sounding together for a duration,
with ties (``NoteEvent/TiedPitch``) where a note continues from one event into
the next. A work’s `extractNoteEvents()` does the same across every part, each
part’s strands merged, and tags each event with its part and attack time.

## Parameter maps and the instrument table

A part has two parameter maps and an instrument table, which work like
IvorTiming’s `TempoMap`: a list of entries, each a value that takes effect at a
time, with a default for an empty one. Each entry has an ``EntryID`` that keeps
naming it across edits, and all three share `insert`, `update`, `move`,
`remove`, and `merge`.

 Type                 | Value              | Default                      | Represents
:---                  |:-----              |:------                       |:----------
 ``DynamicMap``       | ``Dynamic``        | ``Dynamic/mp``               | A loudness from 0 to 1; presets from `pppp` to `ffff`
 ``InstrumentTable``  | ``InstrumentID``   | ``Work/defaultInstrumentID`` | A reference to one of the work’s instrument definitions
 ``PanMap``           | ``Pan``            | ``Pan/center``               | A direction in 3-D space, as horizontal and vertical angles

Subscripting a dynamic map with a time gives the level in effect there,
interpolated between entries. A ``Pan`` can be made from, and folded down to, a
stereo position from −1 (hard left) to 1 (hard right).

An instrument table doesn’t interpolate. Subscripting it with a time gives the
``InstrumentID`` of the last entry at or before that time, which holds until the
next entry.

### Instruments

An instrument definition is an `Instrument`, from
[IvorInstrument](https://github.com/eBardX/IvorInstrument): a name, an optional
short name, and a profile — family, MusicXML sound ID, and default General MIDI
program — copied from IvorInstrument’s catalog or made from scratch. A work
holds its definitions in ``Work/instruments``, keyed by ``InstrumentID``, and
names one of them its default (``Work/defaultInstrumentID``). A new work has one
definition, a copy of `Instrument.vanilla`, as its default.

Instrument tables refer to definitions by ID. A table can leave a *gap* — before
its first entry, throughout when it’s empty, or from an entry whose ID is `nil`
— and the work’s default plays there; the table itself doesn’t know which
definition that is, so its subscript returns `nil` in a gap.
``Work/instrumentID(in:strand:at:)`` and ``Work/instrument(in:strand:at:)``
resolve gaps to the default, and the `instrumentIDs(playedBy:)` methods and
``Work/partsByInstrument`` report what plays where.

```swift
let flute = try work.addInstrument(Instrument(name: "Flute")!)

try work.modifyPart(melody, as: Part<ScoreTime, Pitch>.self) { part in
    part.instrumentTable.insert(time: 2, instrumentID: flute)   // Vanilla, then flute
}

try work.modifyInstrument(flute) { _ = $0.rename(to: "Flute 1") }
try work.setDefaultInstrument(flute)
```

``Work/removeInstrument(_:)`` removes a definition no table refers to, and
``Work/replaceInstrument(_:with:)`` points every entry at another definition
first. The default can be neither removed nor replaced. A part or strand edit
that leaves a table referring to an unknown ID is undone, and throws
``Work/Error/unknownInstrumentID(_:)``. Definitions are part of the music, so a
locked work’s can’t change.

What an instrument sounds like when the part plays is up to a realization (see
[Realizations](#Realizations)).

### Transposition

A definition’s profile can give a transposition (`Instrument.Transposition`): the
interval a transposing instrument, such as a clarinet in B♭ or a guitar, sounds
from what it reads. Pitches are always stored as they sound, at concert pitch,
whatever the instrument; the written pitch is derived from them and never
stored. A standard-notation work (pitches spelled, score or wall time) has a
written view of each part; works of frequencies or key numbers don’t.

``Work/writtenPitchMap(for:strand:)-(Part<ScoreTime,Pitch>,_)`` gives a part’s
``Work/WrittenPitchMap``: for each time, the transposition of the instrument in
effect (a gap counting as the default), the written key, and the written form
of a concert pitch, or the concert pitch of a written one. With `strand: nil`
it follows the part’s own instrument table; given a strand, it follows the
table that strand uses. A clef that already says the octave, such as a tenor’s
treble clef with an 8 below it (``Extra/exportClef``), stands in for the
transposition, so those notes are written as they sound. A map that transposes
nothing is an identity (``Work/WrittenPitchMap/isIdentity``).

```swift
let map = work.writtenPitchMap(for: clarinetPart)

map.writtenPitch(forConcert: .c4, at: 0)        // D4, for a clarinet in B♭
map.writtenKey(at: 0)                           // D major, in concert C major
map.writtenKeyChanges                           // where a written score puts key signatures
```

The written key is the concert key moved by the transposition, respelled
twelve fifths toward none when that takes it past seven sharps or flats and
past the concert key’s own count; written pitches are respelled with it by a
diminished second unless that would give a double accidental. Reading a written
pitch back gives a concert pitch that sounds the same and writes the same way.
``Work/transposition(in:strand:at:)`` answers a single lookup, and
``Work/instrumentID(equalTo:)`` finds a definition the work already has.

### Playability

A definition’s profile can give its ranges (`Instrument.Ranges`): the written
pitches it can play at all (possible), and those a professional or an amateur
player can be expected to play, each a list of spans with gaps allowed. A work
has a ``Work/targetGrade``, professional or amateur, that a part can override
(``Part/targetGrade``, `nil` to follow the work); ``Work/targetGrade(for:)``
gives the one in force. A new work targets professionals. Both are time-neutral,
so no transform changes them, and conversions, duplication and joining carry a
part’s along (a joined part keeps the first part’s).

``Work/playabilityIssues(context:)`` checks the whole work and returns each
``Work/PlayabilityIssue`` in part order, then written time, the most serious
first at one time:

- A note sounding a pitch outside its instrument’s possible range is an error
  (``Work/PlayabilityIssue/Kind/outsidePossibleRange``); one inside it but
  outside the part’s target grade’s range is a warning
  (``Work/PlayabilityIssue/Kind/outsideTargetRange(_:)``). Each says which side
  (``Work/PlayabilityIssue/side``), and the fewest whole octaves, up to three,
  that bring every pitch the note sounds into the range it misses
  (``Work/PlayabilityIssue/octaveShift``), if any;
  ``Work/transpose(byOctaves:context:scope:)`` makes that move.
- A part with harp pedal or muffle entries that never plays a pedal harp gives a
  notice (``Work/PlayabilityIssue/Kind/harpDataWithoutPedalHarp``), at its first
  entry. ``Work/playsPedalHarp(_:)`` says whether a part plays one.
- More different pitches at one attack, as written, than the part’s players can
  sound give a warning (``Work/PlayabilityIssue/Kind/tooManyNotes(count:limit:)``).
  The limit is the instrument’s (`Instrument.Profile.maximumPolyphony`) times the
  part’s ``Part/players``: one unless set, and unlimited for a section
  (``Players/section``). A marked roll counts as no more than the limit, and so does
  a chord of up to four notes on a bowed string.
- Too little time to change instruments partway through a part gives a warning
  (``Work/PlayabilityIssue/Kind/tooLittleChangeTime(available:needed:)``), at the
  first note on the new one. The time needed is that instrument’s
  (`Instrument.Profile.changeTime`), else the work’s
  (``Work/instrumentChangeTime``), else five seconds. Two definitions made from
  one library or catalog instrument count as the same instrument.
- Pedal entries while the part plays an instrument without that pedal
  (`Instrument.Profile.pedals`) give a notice
  (``Work/PlayabilityIssue/Kind/pedalNotOnInstrument(_:)``), one for each run
  of them under one instrument, at its first entry. The instrument is the one
  in force in the part’s own table, since pedals belong to the part.

The range checks hear the work as it sounds. It’s rendered, so every pitch a
note sounds counts: both ends of a glide, and the pitches its ornament adds,
such as a trill’s upper note. The ranges in force are those of the instrument
at the note’s written attack, through its strand’s table if it has one, with a
gap played by the default, moved to sounding pitch through its transposition.
Pitches and range bounds are compared as frequencies through a
``Work/ConvertContext``, the same one a conversion takes: standard pitches and
bounds through its tuning system and pitch standard, keyboard pitches through its
keyboard layout, frequencies as they are. A pitch less than half a 12-TET
semitone outside a span is in it, so range edges allow for tuning. A note that
can’t be converted, or an instrument without ranges or with a range the context
can’t convert, isn’t checked. Each written note gives at most one issue, the most
serious, at what’s written.

```swift
let issues = try work.playabilityIssues(context: .default.tuningSystem(meantone))

for issue in issues where issue.severity == .error {
    print(issue.kind, issue.side, issue.noteID, issue.time)
}
```

Like a ``Work/Problem`` or a ``Work/HarpPedalIssue``, issues are worked out each
time, never stored, and never stop playback or export. They’re kept apart from
both: problems are about what rendering can’t follow, and harp pedal issues
about a harp part’s pedaling.

## Pedals

A part’s ``Part/pedals`` is a dictionary of ``PedalTable`` values keyed by
`Pedal` (from IvorInstrument): the sustain, sostenuto, and soft pedals, and the legato and
portamento footswitches. Each pedal has its own timeline, so one can stay down
while another changes. A pedal with no table is up throughout, and an empty
table is dropped when it is assigned.

```swift
try work.modifyPart(melody, as: Part<ScoreTime, Pitch>.self) { part in
    var sustain = PedalTable<ScoreTime>()

    sustain.insert(time: 0, level: .down)
    sustain.insert(time: 1, level: .up)       // a re-pedal: up, then down again
    sustain.insert(time: 1, level: .down)
    sustain.insert(time: 2, level: Pedal.Level(plain: "1/2")!)   // half-pedal

    part.pedals[.sustain] = sustain
}
```

Like an instrument table, a pedal table doesn’t interpolate: each entry is a
step whose ``IvorInstrument/Pedal/Level`` holds until the next entry, and the pedal is up
before the first. A level runs from ``IvorInstrument/Pedal/Level/up`` (0) to
``IvorInstrument/Pedal/Level/down`` (1); a level in between is a partly lowered pedal, such
as a half-pedaled damper, and counts as down (``IvorInstrument/Pedal/Level/isDown``) from
1/2. Subscripting a table with a time gives the level in effect there.

Entries at the same time keep the order they were inserted in, and the last of
them sets the level from then on. So a re-pedal — the pedal let up and pressed
again at one instant — is an up entry followed by a down entry at the same
time, and both are kept. ``PedalTable/insert(time:level:extras:before:)`` adds
the up entry ahead of an existing down entry. An entry identical to its
neighbor at the same time adds nothing, so it is folded into that neighbor.

A pedal table recorded from a controller can hold many small steps.
``PedalTable/simplify(_:)`` reduces them without changing when the pedal goes
down or comes up: ``IvorInstrument/Pedal/SimplifyMode/snap`` leaves a plain down/up switch,
and ``IvorInstrument/Pedal/SimplifyMode/merge(tolerance:)`` keeps a gradual sweep, with a step
for about every `tolerance` of travel. It returns the IDs of the entries it
removed.

## Harp pedals

A pedal harp has seven pedals, one per letter, each setting every string of its
letter to flat, natural, or sharp. A `HarpPedals` value, from IvorInstrument,
is a full setting, and
a part’s ``Part/harpPedals`` is a ``HarpPedalTable`` of them: each entry a step
whose setting holds until the next. A part with an empty table isn’t a harp
part. Before the first entry nothing is in force, which is different from all
naturals, so the table’s subscript returns `nil` there.

```swift
let start = HarpPedals(key: work.scoreKeyTable?.key(at: 0) ?? .atonal)  // from the key
let change = try HarpPedals.Changes(parsing: "F♯ G♭")

try work.modifyPart(harp, as: Part<ScoreTime, Pitch>.self) { part in
    part.harpPedals.insert(time: 0, pedals: start)
    part.harpPedals.insert(time: 2, pedals: start.applying(change))
}
```

Harpists read *changes* between settings, such as `F♯ G♭`, and
`HarpPedals.Changes` holds them: ``HarpPedalTable/changes(at:)`` gives what an
entry changes, and `HarpPedals.Changes(parsing:)` reads them from text.
There’s at most one entry per time; inserting at an occupied time replaces that
entry’s setting, and ``HarpPedalTable/simplify()`` removes entries that repeat
the setting before them. Time transforms carry the table
(``TransformTargets/harpPedal``); pitch transforms leave it alone.

``Work/harpPedalIssues(partID:rules:)`` checks a harp part in a standard-pitch
work: notes the setting in force doesn’t cover, combinations of pedals no
harpist can move at once, changes too soon after the same foot’s last one, and
pedals moved while a string of their letter still rings: a bass wire string, or,
for a shorter time, a gut or nylon one. It checks
the rendered work, so ornaments and fermata holds count, and reports each
``Work/HarpPedalIssue`` at the written note or entry. An uncovered note’s issue also
carries a ``Work/HarpPedalIssue/fix``, when there is one: the changes that, made at
its ``Work/HarpPedalIssue/fixTime``, would cover every pitch the note sounds. A fix never
has one foot move two pedals at once, even two adjacent ones, which the checks only warn of.
When another
spelling of the note is covered already, ``Work/HarpPedalIssue/respelling`` gives it.
`HarpPedalRules` sets the thresholds. Like problems, issues are worked out each
time, and never stop playback or export. A change too soon, and one while a string
rings, carry a ``Work/HarpPedalIssue/timing``: how soon it came, against the time
recommended.

``Work/pedalHarpPart(_:from:rules:addingMuffles:allowingRespelling:)`` works out a harp part’s settings,
replacing the part’s table, or the entries from a time on:

```swift
try work.pedalHarpPart(harp)                                   // the whole part
try work.pedalHarpPart(harp, from: .score(16))                 // keeps the entries before 16
try work.pedalHarpPart(harp, addingMuffles: true)              // and muffles what still rings
try work.pedalHarpPart(harp, allowingRespelling: true)         // and respells where it helps
```

With the spelling fixed, the pedal moves themselves aren’t a choice: each letter moves
when the position its notes need switches. The pedaler chooses when each move falls, and
which moves share a change, weighing what the checks report: it keeps the timing warnings few,
and prefers a change under the note it affects, then on a strong beat, then at a rest. It
never moves two pedals at once with one foot: where the notes leave no other way, it leaves a
note uncovered. Every other note that a setting can play is covered; what’s left shows in the
checks. With `addingMuffles`, a change that can’t escape its ringing strings gets a muffle of
them at its time, or of as many as one hand can reach, the bass wire strings first.

With `allowingRespelling`, the pedaler may also play a note on another string, spelling it E♯
for F or C♭ for B, where that covers a note, avoids a warning or saves a move. It respells as
few notes as it can, and prefers flats. A respelled pitch names the same piano key, so the part
sounds the same in 12-TET, but not in every tuning.

### Muffles

A harpist muffles ringing strings with the hands, most often before a pedal change, so that
the moving pedal doesn’t buzz against a string still sounding. A `HarpMuffle` is one of
four flavors: all strings, the bass wire strings (at or below the rules’
`wireStringTop`), a range of strings, or named strings. A string is a
`HarpString`: a letter and an octave, as spelled, with no accidental of its own. A part’s
``Part/harpMuffles`` is a ``HarpMuffleTable``, where several muffles may share a time:

```swift
let strings = try HarpMuffle(parsing: "D3 A3")

try work.modifyPart(harp, as: Part<ScoreTime, Pitch>.self) { part in
    part.harpMuffles.insert(time: 3, muffle: .bassWire)
    part.harpMuffles.insert(time: 5, muffle: strings)
}
```

Named strings are muffled by the fingers of one hand, four at most and within a tenth: `C4 E4
G4 C5`, but not `C4 C5 C6`. `HarpMuffle.isPlayable` tells whether a muffle can be played, and
`HarpMuffle.reachableStrings(_:with:preferring:)` picks the strings one hand can reach. The
strings named at one time are all for the same hand, however many entries name them
(``HarpMuffleTable/namedStrings(at:)``). A table takes a muffle no hand can play, since one may
come from another program, but ``Work/harpPedalIssues(partID:rules:)`` reports it as an error.

A muffle that covers a ringing string, after the string’s attack and no later than the
change, clears the ringing-string warning, whose issue names the string
(``Work/HarpPedalIssue/ringingString``); the pedaler counts muffles the same way and keeps
them. The time transforms carry muffles with the harp pedals; transposing or inverting a
whole part moves the strings a range or named-string muffle names with its notes.

## Marks and interpretation rules

A part’s ``Part/markTable`` holds the signs that stop the music but aren’t on a
note: a fermata over a rest, a barline, or any span (``Mark/fermata(_:span:)``),
and a caesura (``Mark/caesura(_:)``). Its entries are kept in time order,
and time transforms carry them like pedal entries (``TransformTargets/mark``),
scaling a fermata’s span with the time.

A work’s ``Work/interpretationRules`` and a part’s
``Part/interpretationRules`` say how ornaments, fermatas, and caesuras play
when a note’s own execution doesn’t. A part’s rules override its work’s field
by field (``InterpretationRules/resolved(work:part:)``), and anything still
unset comes from a built-in default. Every rule is time-neutral — shares,
factors, notes per second, and seconds — so no transform or conversion changes
them.

## Rendering

``Work/rendered(options:)`` turns every note’s ornamentation into the plain
notes that sound, for playback and export: grace figures, trills, mordents,
tremolos, and rolled chords. Each plays as its own execution says, else as its
part’s and work’s interpretation rules say, else by the built-in
``RenderingDefaults``. Grace notes before the first beat, or a chord rolled into
it, move everything later by a ``Work/Rendering/LeadIn``; in a score-time work the
pickup grows to make room.

A grace figure before a note falls before or on the beat. Its execution can say
which (``GracePlacement``), or give amounts of time to take from the notes on
either side, which win over a placement; otherwise the rules say, by whether the
figure is slashed.

Then each fermata holds every part — the longest hold at each moment wins — and
each caesura pauses them. ``RenderingOptions/FermataMode`` says how: by slowing
the tempo over the held span, so the bar grid stays (the default, in a score-time
work); by inserting the time, so everything later moves; or not at all. A wall
work, which has no tempo map, inserts the time. The rendered work has no
fermatas or caesuras left; ``Work/Rendering/fermataTimes`` says where each one
now starts.

```swift
let rendering = try work.rendered(options: RenderingOptions(fermataMode: .tempoChanges))

play(rendering.work)
```

For playing, ``RenderingOptions/letsHarpStringsRing`` lets a harp part’s notes ring on past
their written length, as the strings do, until each string is muffled, played again, or
its pedal moves, or its ring time from the part’s `HarpPedalRules` runs out. Each says how long it was held
before ringing on, as ``Extra/heldSeconds``. In a part that
also plays other instruments, only the harp’s notes ring. Likewise,
``RenderingOptions/rollsHarpChords`` lightly rolls a harp part’s chords that have no arpeggio
sign, as harpists do, unless ``ArpeggioRules/harpChords`` in the rules keeps them flat or the
chord is under a bracket (see ``Work/bracketChords(_:)`` and ``Work/removeBrackets(from:)``).
And ``RenderingOptions/soundsHarpHarmonics`` plays a harp’s notes marked as harmonics (see
``Work/markHarmonics(_:)`` and ``Work/unmarkHarmonics(_:)``) an octave above the string they’re
written at.

A conversion keeps fermatas and caesuras as signs, unless it’s asked to apply
them: ``Work/convert(timeBasis:pitchNotation:context:dropsUnconvertibleNotes:appliesFermataHolds:)``
and ``Work/warped(appliesFermataHolds:)`` take `appliesFermataHolds`.

### Problems

``Work/problems()`` lists what rendering can’t follow exactly as written:
fermatas at one moment with different holds, a note’s fermata while another
strand attacks, grace notes whose timings can’t be played in order, and rolled
chords whose tones disagree. Each ``Work/Problem`` is an error or a warning,
with its part, note, and time where it has them. Problems are worked out each
time, never stored, and rendering goes ahead regardless.

To edit what an ornament plays, ``Work/writeOutOrnaments(of:)`` replaces the
ornaments of some notes with plain notes that sound the same.
``Work/resolvingGraceTimes()`` keeps the figures, but gives each grace note its own
share of the time its figure takes, for a format that can say no more than that.

## Meters

A score-time work’s ``MeterTable`` says where its barlines and felt beats fall.
Its meter never changes timing: score time counts whole notes whatever the
meter. Each entry is a `Meter` (from IvorTiming) — such as 3/4, 6/8, 2+2+3/8,
3/4+3/8, 4/3, or `Meter.free` — that starts a new bar at its time, and the table has a pickup:
a first bar shorter than its meter, counted as bar 0.

```swift
try work.modifyMeterTable { table in
    _ = try? table.insert(scoreTime: .zero, meter: Meter(plain: "6/8")!)
    _ = try? table.insert(scoreTime: 3, meter: Meter(plain: "2+2+3/8")!)
    try? table.setPickup(.eighth)
}

work.meterTable?.position(at: ScoreTime(plain: "1/2")!)  // bar 1, beat 2
```

A meter’s `pulse` gives its felt beats: two dotted quarter notes for
6/8, and a quarter, a quarter, and a dotted quarter for 2+2+3/8. An entry can
instead have a pulse set by hand (``MeterTable/Entry/customPulse``), so that a
plain 7/8 is felt as 2+2+3, or a slow 6/8 in six; ``MeterTable/pulse(at:)`` gives
the one in effect. The table
answers where a time falls (``MeterTable/position(at:)``), the reverse
(``MeterTable/scoreTime(bar:beat:offset:)``), and which bars overlap a range
(``MeterTable/bars(overlapping:)``). An entry that repeats the meter before it,
to cut a bar short, is a restart (``MeterTable/isRestart(entryID:)``).

## Keys

A work’s ``KeyTable`` says which key is in effect where, in either time basis:
``Work/scoreKeyTable`` and ``Work/wallKeyTable`` read it. Each entry
is a `Key` (from IvorTuning): atonal, diatonic (one of the 15 diatonic
signatures, with a mode (F♯ minor, say) or without one), or custom (any other
signature, such as {B♭, F♯}). A key is descriptive: it never changes how a note
is spelled or played. Before the first entry nothing is said about the key, and
entries can fall anywhere, not only on barlines.

```swift
try work.modifyScoreKeyTable { table in
    _ = try? table.insert(time: .zero,
                          key: Key.diatonic(tonic: .fSharp, mode: .minor)!)
}

work.scoreKeyTable?.key(at: 4)  // F♯ minor
```

A work can also work out its keys from its notes.
``Work/detectedScoreKeys(options:)`` returns a key table without changing the
work: one key for the whole work by default, or, with changes allowed, a key per
bar that changes where the music does. A ``Work/KeyDetectionOptions`` scope
chooses which parts and strands count. ``Work/detectedWallKeys(options:)`` does
the same for a wall-time work, which has no bars, in segments of
``Work/KeyDetectionOptions/wallSegmentLength`` (2 seconds by default).
``Work/simplifiedScoreKeys(sensitivity:scope:)`` and
``Work/simplifiedWallKeys(sensitivity:wallSegmentLength:scope:)`` instead return
the work’s own key table with only its predominant keys kept, never adding or
moving an entry. None needs the work unlocked; apply the result with
``Work/modifyScoreKeyTable(_:)`` or ``Work/modifyWallKeyTable(_:)``. All use
IvorTuning’s `KeyDetector`.

```swift
let detected = try work.detectedScoreKeys(options: .init(changes: .allowed(.usual)))

try work.modifyScoreKeyTable { $0 = detected }
```

## Transforming a work

A work transforms its notes in place. Each transform applies to the notes a
``Work/Scope`` takes: by default ``Work/Scope/all``, the whole work, or any mix
of whole parts, whole strands, and single notes, built with
``Work/Scope/init(parts:)``, ``Work/Scope/init(strands:)``, and
``Work/Scope/init(notes:)`` and combined with ``Work/Scope/union(_:)``:

- **Pitch:** `transpose(by:movesKeys:alsoCarry:scope:)`, by an interval of the
  work’s own pitch notation — an `Interval`, a `Ratio`, or a `NoteDistance` — and
  `invert(around:movesKeys:alsoCarry:scope:)`, which mirrors pitches within a
  range. `transpose(byOctaves:context:scope:)` moves notes by whole octaves in
  any pitch notation, leaving the keys alone.
- **Spelling:** `respell(scope:alongside:)`, for a standard-pitch work, spells
  the scope’s notes afresh from the notes around them, as converting to standard
  pitch does. Each part is spelled with all of its strands, and with the notes of
  other parts that a second scope takes; only the scope’s notes change, and each
  keeps its 12-TET key.
- **Time:** `augment(by:anchor:applyTo:alsoCarry:keepingSound:scope:)`,
  `diminish(by:anchor:applyTo:alsoCarry:keepingSound:scope:)`,
  `move(by:applyTo:alsoCarry:scope:)`, `reverse(within:applyTo:alsoCarry:scope:)`,
  and `quantize(to:applyTo:alsoCarry:scope:)`.

```swift
try work.transpose(by: DirectedInterval(interval: .perfect5, direction: .ascending))
try work.augment(by: 2, anchor: ScoreTime.zero) // twice as slow, from the start
```

The time transforms come in a score-time and a wall-time form, so give the anchor
(or the duration, or the range) in the work’s own time type. They carry tables along
with the notes, but only a table when the scope covers everything that shares it: the
work’s tempo map, meter table, and key table (in either time basis) need the whole work; a part’s pedals,
harp pedals and muffles, pan, and marks need the whole part; the part’s instrument table and dynamic map
need every strand that uses them; and a strand’s own need the whole strand (for
some of its notes, only the entries within their time range go). Wholes add up
— naming every strand of a part covers the part — but notes never do. `applyTo`
takes a ``TransformTargets`` set to choose which kinds go along, and `alsoCarry`
opts in a shared table the scope doesn’t cover. When the meter table goes along, the meter is
re-notated so that every note keeps its bar and beat: 3/4 augmented by 2 becomes
3/2. Augment and diminish can also keep the sound (`keepingSound`), by scaling
each tempo’s unit with the music: 3/8 at ♪ = 240, augmented by 2, becomes 3/4 at
♩ = 240. Quantize never moves the meter table or the key table. The
pitch transforms move the keys too, when the scope carries them, unless
`movesKeys` is `false`. Where a key can’t follow — a transposition by a ratio
more than 25 cents from a whole number of semitones, or any inversion of
absolute pitch — the keys are removed. A transform
whose interval or time type doesn’t match the work throws
``Work/Error/pitchNotationMismatch(expected:)`` or
``Work/Error/timeBasisMismatch(expected:)``. Parts and note tables have the same
transforms, for working on one at a time.

A part’s transforms take `noteIDs` instead of a scope, and follow the same rule.
When a shared table is opted in for some notes, the entries carried are those
within the notes’ time range, with one addition for pedals: if a pedal is still
down at the end of that range, the next entry in its table, which ends the
press, is carried too. Otherwise, moving the selection would leave its release
behind, and the pedal would stay down from the moved notes’ end until wherever
the old release was.

``Work/scope(matching:within:)`` finds notes for a scope: those in a time range,
by attack, by sounding, or contained wholly within it, in a duration range, and
in a pitch range, by start pitch, end pitch, or either (``Work/Scope/Criteria``).
Criteria can also ask for a ``Work/Scope/Marking``, such as an accent, a trill, or
any ornament.

## Converting a work

``Work/convert(timeBasis:pitchNotation:context:dropsUnconvertibleNotes:appliesFermataHolds:)``
returns a new work in another time basis, pitch notation, or both. It returns
`nil` when the work already has both, so there is nothing to convert. Like
every method that returns a new work, the result has a fresh ``WorkID`` and is
unlocked.

```swift
let midi = try work.convert(timeBasis: .wall, pitchNotation: .keyboard)!
```

Converting pitches uses IvorTuning’s converters, configured by a
``Work/ConvertContext``: a tuning system, a pitch standard, a keyboard layout,
and how strictly a pitch must match a key. The ``Work/ConvertContext/default``
context is the piano layout in 12-tone equal temperament at A4 = 440 Hz.
Converting to standard pitch chooses its spelling from the layout and the
tuning system: by context in 12-tone equal temperament, and by the layout’s
own names in a tuning that tells enharmonics apart, such as a meantone. Each
part’s strands are spelled together, with every other part’s notes as context.
Build another context by changing what you need:

```swift
let context = Work.ConvertContext.default
    .tuningSystem(LinearTemperament.quarterCommaMeantone)
    .pitchStandard(.a415)

let baroque = try work.convert(timeBasis: .score,
                               pitchNotation: .absolute,
                               context: context)
```

A conversion that needs a dependency the context lacks throws an error such as
``Work/Error/missingTuningSystem``. A note whose pitch has no counterpart in the
target notation throws ``Work/Error/unconvertiblePitch(partID:)``, unless
`dropsUnconvertibleNotes` is `true`, which drops it instead. Each part’s pitches
are converted as one passage in performance order, so a pitch speller sees
their context.

Three more conversions change only the time basis, using a tempo map:

- ``Work/warped(appliesFermataHolds:)`` converts score time to wall time with the work’s own tempo
  map — a fixed-media rendering of the tempo curve. The key table’s times
  convert with the notes’. Wall time has no bars, so the meter table is
  dropped.
- ``Work/unwarped(using:)`` converts wall time to score time with a tempo map
  you supply, such as a tapped-in or detected one. The key table’s times
  convert with the notes’, and the meter table starts out empty.
- ``Work/varispeeded(normalTempo:)`` converts score-time, absolute-pitch music to
  wall time like ``Work/warped(appliesFermataHolds:)``, and also shifts each note’s pitch with the
  tempo in effect, as a tape played faster or slower would.

## Realizations

A ``Realization`` is one way of performing a work: which ``Patch`` — a sound on
a synthesizer — each instrument definition sounds as. It has a work-wide
``PatchTable`` of defaults and, for any part that needs one, a patch table of
the part’s own, so `Vanilla` can be a grand piano in one part and a pipe organ
in another. A patch table maps each ``InstrumentID`` to a ``PatchTable/Assignment``:
a patch and, optionally, the MIDI channel to play it on. Removing or replacing
an instrument removes its assignments.

A patch is a General MIDI 1 or 2 instrument, a General MIDI percussion kit or
drum set, or a custom program and bank with an optional name. Every work has at
least one realization; ``Work/replaceRealizations(with:)`` and
``Work/modifyRealization(_:_:)`` edit them, and
``Realization/assignment(for:in:)`` finds the assignment an instrument has in a
part.

## Templates

A ``Template`` is an analysis of a work, or some of it, as Markov chains of note
events, from which new, derived works can be generated.

### Analyzing

``Template/analyzeNoteEvents(in:scope:startingWith:options:name:)`` analyzes the
notes a ``Work/Scope`` chooses of a work: a whole part, some of its strands, or
some of their notes (bars 5–12 of the right hand, say, found with
``Work/scope(matching:within:)``). The chosen notes are merged, from every strand,
into one sequence before analysis, so a chordal texture is learned as
sonorities, and a rest is wherever none of the chosen strands sounds. A scope
that reaches into several parts pools them: each is merged and analyzed as a
sequence of its own, and one template learns them all. The template’s
``Template/sources`` record each part it learned from, with its strands and
whether it learned from a selection of notes (``Template/Source``).

The analysis takes a ``Template/AnalysisOptions`` recipe. The recipe sets the maximum order — the
longest pattern the template remembers — and can also:

- align near-simultaneous attacks and releases
  (``Template/AnalysisOptions/TimingTolerance``), and group near-identical
  durations and pitches (``Template/AnalysisOptions/DurationTolerance`` and
  ``Template/AnalysisOptions/PitchTolerance``);
- record pitches as absolute pitches, pitch classes, or intervals, and
  durations as absolute or relative to the previous one, or leave either out
  (``Template/AnalysisOptions/StateRecipe``) — and learn pitch and duration in
  one chain or two;
- learn transposed, inverted, retrograde, and time-scaled copies along with the
  part (``Template/AnalysisOptions/Variants``); and
- split the part into separate sequences at long rests
  (``Template/AnalysisOptions/RestSplit``).

``Template/analyzeNoteEvents(in:scope:maximumOrder:name:)`` is the exact analysis,
with no tolerances. ``Template/adding(_:of:name:)`` returns a template that has
learned another source as well. Each takes the new template’s name from the
caller; IvorModel never makes up names.

### Refining

Two methods derive a new template from another, leaving the original as it was:

- ``Template/pruning(minimumCount:lowestOrder:name:)`` removes the transitions
  seen too rarely, so that generation follows the source’s habits. Preview it with
  ``Template/pruningPreview(minimumCount:lowestOrder:)``.
- ``Template/removingStates(_:from:name:)`` removes chosen states, such as a wrong
  note. ``Template/Model/removalPreview(of:from:)`` finds the states it would
  leave with no way on.

Each is recorded in the new model’s ``Template/Model/derivations``.

### Generating

`generateWork(name:partName:options:seed:)` generates a new work, with the
given work and part names, from a ``Template/GenerationOptions`` recipe and a
seed. The same template, recipe, and
seed always give the same notes, and the new work records the recipe and seed
in its ``Work/generation``, so it can be generated again or varied. The work
starts out in its source’s key (``Template/SourceContext``), and a score-time
work also in its source’s tempo and meter, with a pickup that puts the first
note as far into its bar as the source’s was, and its one part — with one
unnamed strand — starts in the source’s dynamic, instrument, and pan. These are
read at the source’s first attack, through the strand that attack belongs to.

```swift
let template = try Template.analyzeNoteEvents(in: work,
                                              scope: Work.Scope(parts: [melodyID]),
                                              maximumOrder: 2,
                                              name: "Melody")
let options  = Template.GenerationOptions<ScoreTime, Pitch>(order: 1,
                                                           length: .noteCount(12),
                                                           stopsAtEnd: false)

let variation = try template.generateWork(name: "Variation",
                                          partName: "Melody",
                                          options: options,
                                          seed: 42)
```

The recipe is generic over the template’s time and pitch types;
``Template/AnyGenerationOptions`` wraps one whose types are chosen at run time.
Its main settings are:

- **Order and length.** The order — how many preceding note events choose the
  next, up to the template’s maximum — and the length, as a number of note
  events or a duration.
- **Starting and stopping.** Whether to start at the source’s opening, whether
  generation may stop where a source sequence ends (`stopsAtEnd`, `true` by
  default, so turn it off to reach the full length), whether to back off to
  lower orders at a dead end, and whether to loop.
- **Shape.** A contrast that favors common or rare paths; a blend or morph
  with another order (``Template/GenerationOptions/Mixing``); and, for a
  template with separate pitch and duration chains, options of its own for the
  pitch chain.
- **Limits.** ``Template/GenerationOptions/Constraints`` on pitch range,
  allowed pitches, durations, and rests, and a
  ``Template/GenerationOptions/Cadence`` to end on.
- **Material.** A ``Template/GenerationOptions/Phrase`` to continue, and other
  templates to blend or morph with (``Template/GenerationOptions/TemplateMix``),
  passed to ``Template/generateWork(name:partName:options:seed:mixingWith:)``.

``Template/generateWork(name:partName:options:seed:alongside:)`` generates a part
from each of several templates with one recipe — the four voices of a chorale,
say, each in its own style. The recipe’s length must then be a duration, and it
can’t limit pitches.

To generate into a work that’s already there, use
``Work/generateStrand(from:into:startingAt:options:seed:mixingWith:)``, which adds a new
part, or a new strand of a part, and records its recipe:

```swift
let strandID = try work.generateStrand(from: template,
                                       into: .newPart(name: "Left Hand"),
                                       startingAt: .score(.zero),
                                       options: .standardScore(options),
                                       seed: 42)

if try work.strandMatchesGeneration(strandID, from: [template]) {
    try work.regenerateStrand(strandID,
                              from: [template],
                              options: .standardScore(options),
                              seed: 43)
}
```

Generating again replaces the strand’s notes, so
``Work/strandMatchesGeneration(_:from:)`` tells whether any edits would be lost.
``Work/pitches(_:playableOn:context:)`` finds which pitches an instrument can play,
for a recipe’s pitch range.

## Projects

A ``Project`` holds works, templates, and the user’s own instrument
definitions, and saves them as a `FileWrapper`:

```swift
var project = Project()

project.updateWork(work)            // adds it, or replaces the one with its ID
project.updateTemplate(template)
project.updateInstrument(instrument, for: InstrumentID())

let file     = try project.save()
let reopened = try Project.load(from: file)
```

``Project/removeWork(_:)`` and ``Project/removeTemplate(_:)`` refuse a locked
work or template. A work or template in a project’s file that can’t be read —
saved in an older format, say — doesn’t stop the rest from loading: a template
is left out (see ``Project/skippedTemplates``), and a work is kept unread (see
``Project/unreadableWorks``) and written back as it was when the project is
saved. An instrument definition that can’t be read is written back as it was
too, and left out of ``Project/instruments`` meanwhile. A project’s instrument
definitions are plain values: adding one to a work copies it (keeping any
catalog origin), and editing or removing one changes no work.

## Error handling

Thrown errors conform to `EnhancedError` (from
[XestiTools](https://github.com/eBardX/XestiTools)): each has a `category` of
`"IvorModel"` and a human-readable `message`.

 Type                            | Thrown by
:----                            |:---------
 ``Work/Error``                  | ``Work`` methods: editing a locked work, mismatched types, transforms, conversion
 ``Part/Error``                  | ``Part`` transforms, wrapping the error of the note table, map, or instrument table that failed
 ``NoteTable/Error``             | ``NoteTable`` transforms
 ``DynamicMap/Error``, ``InstrumentTable/Error``, ``PanMap/Error`` | The parameter-map and instrument-table transforms
 ``MeterTable/Error``            | Editing and scaling a meter table
 ``KeyTable/Error``     | Editing and scaling a key table
 ``HarpPedalTable/Error`` | Moving and scaling a harp pedal table’s entries
 ``HarpMuffleTable/Error`` | Moving and scaling a harp muffle table’s entries
 ``PedalTable/Error``            | Re-pedaling, moving, and scaling a pedal table’s entries
 ``MarkTable/Error``             | Moving and scaling a mark table’s entries
 ``Template/Error``              | Analysis, refining, generation, and renaming a locked template
 ``Project/Error``               | Loading, saving, and removing locked works and templates

Methods that look something up by ID return `nil`, or `false`, when nothing has
that ID. Editing a table’s entry or note, a part, or a realization does nothing
for an unknown ID, and so does ``Work/modifyStrand(_:as:_:)``. A work’s other
edits to strands, notes, and instruments, joining parts, and a ``Work/Scope`` that
names an unknown ID throw a ``Work/Error``.

## Concurrency

IvorModel is built for Swift 6 strict concurrency. Every public type is a
`Sendable` value type, so instances can be freely shared across tasks and actor
boundaries.

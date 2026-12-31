# ``IvorModel``

@Metadata {
    @PageColor(blue)
}

A representation-agnostic musical composition model.

## Overview

IvorModel is the foundational data-modeling framework for the Ivor music
ecosystem, providing a representation-agnostic model for musical compositions,
written in Swift.

Designed as a flexible composer’s assistant, IvorModel bridges the gap between
abstract symbolic notation and physical audio performance through a unified,
dual-paradigm architecture. Compositions are organized as projects containing
works, each broken into parts with note events, dynamics, panning, and
instrumentation — all captured at a level natural to a composer, without being
tied to any particular notation system, audio format, or instrument family.

A template system rounds out the model, enabling analysis of existing works and
algorithmic generation of new, derived ones. Together these capabilities make it
straightforward to aggregate, analyze, and transform musical data from disparate
sources before exporting to any destination.

The model is oriented toward Western musical traditions but is not confined to
Western classical music, and aims to accommodate a broader range of musical
practice where possible.

```swift
import IvorModel
import IvorTiming
import IvorTuning

// A work in score time and standard pitch, with one part.
var work = Work(name: "Etude",
                content: .empty(timeBasis: .score,
                                pitchNotation: .standard))
let melody = try work.addPart(name: "Melody")

// Seven quarter notes. Score time counts whole notes, so a quarter note is 1/4.
let pitches = ["C4", "E4", "G4", "E4", "C4", "G3", "C4"]

try work.modifyPart(melody, as: Part<ScoreTime, Pitch>.self) { part in
    part.modifyStrand(part.strandIDs[0]) { strand in
        var attack = ScoreTime.zero

        for name in pitches {
            strand.noteTable.insert(attack: attack,
                                    duration: .quarter,
                                    pitch: Pitch(plain: name)!)
            attack += .quarter
        }
    }
}

// In 3/4, starting with a one-beat pickup.
try work.modifyMeterTable { table in
    _ = try? table.insert(scoreTime: .zero, meter: Meter(plain: "3/4")!)
    try? table.setPickup(.quarter)
}

// Transpose it up a fifth, then convert it to wall time and MIDI note numbers.
try work.transpose(by: DirectedInterval(interval: .perfect5,
                                        direction: .ascending))

let midi = try work.convert(timeBasis: .wall,
                            pitchNotation: .keyboard)!

// Learn the melody, and generate a 12-note variation of it.
let template = try Template.analyzeNoteEvents(in: work,
                                              scope: Work.Scope(parts: [melody]),
                                              maximumOrder: 2,
                                              name: "Melody")
let options  = Template.GenerationOptions<ScoreTime, Pitch>(order: 1,
                                                           length: .noteCount(12),
                                                           stopsAtEnd: false)
let variation = try template.generateWork(name: "Variation",
                                          partName: "Melody",
                                          options: options,
                                          seed: 42)

// Keep them in a project, and save it.
var project = Project()

project.updateWork(work)
project.updateTemplate(template)

let file = try project.save()               // a FileWrapper
```

See <doc:UsingIvorModel> for a full guide to works, parts, notes, parameter
maps, pedals, harp pedals, meters, transforms, conversion, realizations, templates, and projects.

## Topics

### Guides

- <doc:UsingIvorModel>

### Projects and works

- ``Project``
- ``Work``

### Parts and notes

- ``Part``
- ``Strand``
- ``NoteTable``
- ``NoteEvent``

### Parameter maps

- ``Dynamic``
- ``DynamicMap``
- ``Pan``
- ``PanMap``

### Pedals

- ``PedalTable``
- ``IvorInstrument/Pedal/Level``
- ``IvorInstrument/Pedal/SimplifyMode``

### Harp pedals

- ``HarpPedalTable``
- ``HarpMuffleTable``
- ``Work/harpPedalIssues(partID:rules:)``
- ``Work/HarpPedalIssue``
- ``Work/pedalHarpPart(_:from:rules:addingMuffles:allowingRespelling:)``

### Fermatas and caesuras

- ``Fermata``
- ``FermataExecution``
- ``FermataShape``
- ``FermataStretch``
- ``Pause``
- ``CaesuraExecution``
- ``Mark``
- ``MarkTable``

### Rendering

- ``Work/rendered(options:)``
- ``Work/resolvingGraceTimes()``
- ``Work/writeOutOrnaments(of:)``
- ``Work/Rendering``
- ``RenderingOptions``
- ``RenderingDefaults``
- ``WorkTime``

### Problems

- ``Work/problems()``
- ``Work/Problem``

### Playability

- ``Work/playabilityIssues(context:)``
- ``Work/PlayabilityIssue``
- ``Work/transpose(byOctaves:context:scope:)``
- ``Work/instrumentChangeTime``
- ``Work/targetGrade``
- ``Work/targetGrade(for:)``
- ``Players``
- ``Work/playsPedalHarp(_:)``

### Interpretation rules

- ``InterpretationRules``
- ``GraceRules``
- ``OrnamentRules``
- ``ArpeggioRules``
- ``FermataRules``

### Ornamentation values

- ``Proportion``
- ``NotesPerSecond``
- ``AlternationCount``
- ``TremoloStrokes``
- ``OrnamentStart``
- ``OrnamentAcceleration``
- ``OrnamentExtent``
- ``PartnerSide``
- ``PartnerRule``
- ``ArpeggioGroup``
- ``ArpeggioDirection``
- ``ArpeggioAnchor``
- ``GracePlacement``

### Meters

- ``MeterTable``

### Keys

- ``KeyTable``
- ``Work/detectedScoreKeys(options:)``
- ``Work/detectedWallKeys(options:)``
- ``Work/simplifiedScoreKeys(sensitivity:scope:)``
- ``Work/simplifiedWallKeys(sensitivity:wallSegmentLength:scope:)``
- ``Work/KeyDetectionOptions``

### Instruments

- ``Work/instruments``
- ``Work/defaultInstrumentID``
- ``InstrumentID``
- ``InstrumentTable``
- ``Work/WrittenPitchMap``

### Transforms

- ``TransformTargets``
- ``Work/Scope``

### Realizations

- ``Realization``
- ``PatchTable``
- ``Patch``

### Templates

- ``Template``
- ``TemplateDuration``
- ``TemplatePitch``

### Descriptive information

- ``Credit``
- ``RightsNotice``
- ``Remark``

### Identifiers

- ``UniqueID``
- ``WorkID``
- ``PartID``
- ``StrandID``
- ``NoteID``
- ``EntryID``
- ``RealizationID``
- ``TemplateID``

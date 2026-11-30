// © 2026 John Gary Pusey (see LICENSE.md)

@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiNumbers
import XestiTools

//
// The harp pedal issues of a part with no notes and two entries: all natural at 0, then these
// changes (in harp notation, such as "F♯ B♭") at 1.
//
func harpChangeIssues(_ changes: String) throws -> [Work.HarpPedalIssue] {
    try harpIssues(harpPart([], entries: [(0, ""), (1, changes)]))
}

//
// The ID of `part`'s harp pedal entry at this time.
//
func harpEntryID(at time: Number,
                 in part: Part<BeatTime, Pitch>) throws -> EntryID {
    try #require(part.harpPedals.first { $0.time == beatTime(time) }?.entryID)
}

//
// The harp pedal issues of `part`, alone in a standard beat work at this tempo (♩ = 60 by
// default, so a quarter note lasts a second).
//
func harpIssues(_ part: Part<BeatTime, Pitch>,
                tempo: UInt = 60,
                rules: HarpPedalRules = HarpPedalRules(),
                interpretationRules: InterpretationRules? = nil) throws -> [Work.HarpPedalIssue] {
    let work = Work(content: .standardBeat([part], TempoMap(defaultTempo: Tempo(tempo)), MeterTable(), KeyTable()),
                    interpretationRules: interpretationRules)

    return try work.harpPedalIssues(partID: part.partID, rules: rules)
}

//
// The ID of `part`'s first note of this pitch, in any strand.
//
func harpNoteID(_ pitch: Pitch,
                in part: Part<BeatTime, Pitch>) throws -> NoteID {
    let noteIDs = part.strands.compactMap { $0.noteTable.first { $0.startPitch == pitch }?.noteID }

    return try #require(noteIDs.first)
}

//
// A standard beat harp part of these notes with these harp pedal entries: each entry's
// changes (in harp notation, such as "F♯ B♭"), applied to the setting before it, starting from
// all natural. An empty string keeps the setting before (all natural for the first entry).
//
func harpPart(_ notes: [WrittenNote],
              entries: [(time: Number, changes: String)]) throws -> Part<BeatTime, Pitch> {
    var part = try renderingPart(notes)
    var pedals = HarpPedals.allNatural

    for entry in entries {
        if !entry.changes.isEmpty {
            pedals = try pedals.applying(HarpPedals.Changes(parsing: entry.changes))
        }

        part.harpPedals.insert(time: beatTime(entry.time), pedals: pedals)
    }

    return part
}

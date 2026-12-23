// © 2025–2026 John Gary Pusey (see LICENSE.md)

import Foundation
import IvorInstrument
@testable import IvorModel
import IvorTiming
import IvorTuning
import Testing
import XestiArchive
import XestiMarkov
import XestiTools

struct ProjectTests {
}

// MARK: -

extension ProjectTests {
    @Test
    func fetchInstrument() throws {
        let instrument = try #require(Instrument(name: "Bass Recorder"))
        let instrumentID = InstrumentID()
        var project = Project()

        let replaced = project.updateInstrument(instrument, for: instrumentID)

        #expect(!replaced)
        #expect(project.fetchInstrument(instrumentID) == instrument)
        #expect(project.fetchInstrument(InstrumentID()) == nil)
        #expect(project.instruments == [instrumentID: instrument])
    }

    @Test
    func fetchTemplate() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(mc))))
        var project = Project()

        _ = project.updateTemplate(tmpl)

        #expect(project.fetchTemplate(tmpl.templateID) == tmpl)
    }

    @Test
    func fetchTemplate_missing() {
        let project = Project()
        let id = TemplateID()

        #expect(project.fetchTemplate(id) == nil)
    }

    @Test
    func fetchWork() {
        let work = Work(name: "Symphony")
        var project = Project()

        _ = project.updateWork(work)

        #expect(project.fetchWork(work.workID) == work)
    }

    @Test
    func fetchWork_missing() {
        let project = Project()
        let id = WorkID()

        #expect(project.fetchWork(id) == nil)
    }

    @Test
    func init_empty() {
        let project = Project()

        #expect(project.instruments.isEmpty)
        #expect(project.templates.isEmpty)
        #expect(project.works.isEmpty)
    }

    @Test
    func load_ignoresDirectoryAmongInstruments() throws {
        let instrument = try #require(Instrument(name: "Ocarina"))
        let instrumentID = InstrumentID()
        var project = Project()

        project.updateInstrument(instrument, for: instrumentID)

        let root = try project.save().unzip()
        let instruments = try #require(root.fileWrappers?["instruments"])
        let file = FileWrapper(regularFileWithContents: Data("stray".utf8))
        let directory = FileWrapper(directoryWithFileWrappers: ["stray.txt": file])

        directory.preferredFilename = "nested"
        instruments.addFileWrapper(directory)

        let archive = try root.zip()

        #expect(try archive.unzip().fileWrappers?["instruments"]?.fileWrappers?["nested"]?.isDirectory == true)
        #expect(try Project.load(from: archive).instruments == [instrumentID: instrument])
    }

    @Test
    func load_instrumentsNotADirectory_hasNone() throws {
        let work = Work(name: "My Work")
        var project = Project()

        project.updateWork(work)

        let root = try project.save().unzip()

        try root.removeFileWrapper(#require(root.fileWrappers?["instruments"]))
        root.addRegularFile(withContents: Data("stray".utf8),
                            preferredFilename: "instruments")

        let loaded = try Project.load(from: root.zip())

        #expect(loaded.instruments.isEmpty)
        #expect(loaded.fetchWork(work.workID) == work)
    }

    @Test(arguments: ["flute.sexp", "I$0123456789ABCDEFGHIJKL.txt"])
    func load_keepsMisnamedInstrumentFile(_ fileName: String) throws {
        let instrument = try #require(Instrument(name: "Ocarina"))
        let instrumentID = InstrumentID()
        var project = Project()

        project.updateInstrument(instrument, for: instrumentID)

        //
        // Adds a copy of the instrument's readable file, under a name that isn't an ID's.
        //
        let root = try project.save().unzip()
        let instruments = try #require(root.fileWrappers?["instruments"])
        let contents = try fileContents(of: root,
                                        ["instruments", "\(instrumentID.stringValue).sexp"])

        instruments.addRegularFile(withContents: contents,
                                   preferredFilename: fileName)

        let loaded = try Project.load(from: root.zip())
        let resavedRoot = try loaded.save().unzip()

        #expect(loaded.instruments == [instrumentID: instrument])
        #expect(try fileContents(of: resavedRoot, ["instruments", fileName]) == contents)
    }

    @Test
    func load_keepsUnreadableInstrument() throws {
        let readable = try #require(Instrument(name: "Readable"))
        let readableID = InstrumentID()
        let unreadableID = InstrumentID()
        var project = Project()

        project.updateInstrument(readable, for: readableID)
        project.updateInstrument(InstrumentCatalog.Entry.flute.instrument(), for: unreadableID)

        let root = try project.save().unzip()
        let path = ["instruments", "\(unreadableID.stringValue).sexp"]

        try rewriteFile(root, path) {
            $0.replacingOccurrences(of: "(name ", with: "(label ")
        }

        let original = try fileContents(of: root, path)
        let loaded = try Project.load(from: root.zip())

        #expect(loaded.instruments == [readableID: readable])

        //
        // Saved, it's kept unread, its file unchanged.
        //
        let resavedRoot = try loaded.save().unzip()

        #expect(try fileContents(of: resavedRoot, path) == original)
        #expect(try Project.load(from: resavedRoot.zip()).instruments == [readableID: readable])
    }

    @Test
    func load_keepsUnreadableWork() throws {
        let readable = Work(name: "Readable")
        let unreadable = Work(name: "Unreadable")
        var project = Project()

        project.updateWork(readable)
        project.updateWork(unreadable)

        let root = try project.save().unzip()
        let path = ["works", "\(unreadable.workID.stringValue).sexp"]

        try rewriteFile(root, path) {
            $0.replacingOccurrences(of: "(version \(Work.currentVersion))", with: "(version 3)")
        }

        let original = try fileContents(of: root, path)
        let loaded = try Project.load(from: root.zip())
        let kept = try #require(loaded.unreadableWorks.first)

        #expect(loaded.works.map(\.workID) == [readable.workID])
        #expect(kept.workID == unreadable.workID)
        #expect(kept.name == "Unreadable")
        #expect(!kept.reason.isEmpty)

        //
        // Saved, it comes back unread, its file unchanged.
        //
        let resavedRoot = try loaded.save().unzip()
        let reloaded = try Project.load(from: resavedRoot.zip())

        #expect(reloaded.unreadableWorks.map(\.workID) == [unreadable.workID])
        #expect(try fileContents(of: resavedRoot, path) == original)
    }

    @Test
    func load_missingWorkFile_isForgottenOnSave() throws {
        let work = Work(name: "Gone")
        var project = Project()

        project.updateWork(work)

        let root = try project.save().unzip()
        let works = try #require(root.fileWrappers?["works"])

        try works.removeFileWrapper(#require(works.fileWrappers?["\(work.workID.stringValue).sexp"]))

        let loaded = try Project.load(from: root.zip())

        #expect(loaded.unreadableWorks.map(\.workID) == [work.workID])
        #expect(loaded.unreadableWorks.first?.name == nil)
        #expect(try Project.load(from: loaded.save()).unreadableWorks.isEmpty)
    }

    @Test
    func load_notAProject_throws() {
        #expect(throws: Project.Error.self) {
            try Project.load(from: FileWrapper(regularFileWithContents: Data("not a project".utf8)))
        }
    }

    @Test
    func load_skipsTemplateInOldFormat() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let current = Template(name: "Current", content: .standardScore(Template.Model(chains: .joint(markovChain))))
        let old = Template(name: "Old", content: .standardScore(Template.Model(chains: .joint(markovChain))))
        let work = Work(name: "My Work")
        var project = Project()

        project.updateTemplate(current)
        project.updateTemplate(old)
        project.updateWork(work)

        //
        // Rewrites `old` as a template in an earlier format version.
        //
        let root = try project.save().unzip()
        let templates = try #require(root.fileWrappers?["templates"])
        let oldFileName = "\(old.templateID.stringValue).sexp"
        let oldFile = try #require(templates.fileWrappers?[oldFileName])
        let oldData = try #require(oldFile.regularFileContents)
        let oldText = try #require(String(bytes: oldData, encoding: .utf8))
            .replacingOccurrences(of: "(version \(Template.currentVersion))", with: "(version 3)")

        #expect(oldText.contains("(version 3)"))

        templates.removeFileWrapper(oldFile)
        templates.addRegularFile(withContents: Data(oldText.utf8),
                                 preferredFilename: oldFileName)

        let loaded = try Project.load(from: root.zip())

        #expect(loaded.fetchTemplate(current.templateID) != nil)
        #expect(loaded.fetchTemplate(old.templateID) == nil)
        #expect(loaded.fetchWork(work.workID) != nil)
        #expect(loaded.skippedTemplates.map(\.templateID) == [old.templateID])
        #expect(loaded.skippedTemplates.first?.name == "Old")
    }

    @Test
    func load_skipsTemplateMissingAKey() throws {
        let markovChain = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let template = Template(name: "Partial", content: .standardScore(Template.Model(chains: .joint(markovChain))))
        var project = Project()

        project.updateTemplate(template)

        let root = try project.save().unzip()

        try rewriteFile(root,
                        ["templates", "\(template.templateID.stringValue).sexp"]) {
            $0.replacingOccurrences(of: "analysisSummary", with: "somethingElse")
        }

        let loaded = try Project.load(from: root.zip())
        let skipped = try #require(loaded.skippedTemplates.first)

        #expect(loaded.templates.isEmpty)
        #expect(skipped.templateID == template.templateID)
        #expect(skipped.name == "Partial")
        #expect(!skipped.reason.isEmpty)
        #expect(try Project.load(from: loaded.save()).skippedTemplates.isEmpty)
    }

    @Test
    func load_unsupportedVersion_throws() throws {
        let root = try Project().save().unzip()
        let manifest = try #require(root.fileWrappers?["manifest.sexp"])
        let data = try #require(manifest.regularFileContents)
        let text = try #require(String(bytes: data, encoding: .utf8))
            .replacingOccurrences(of: "(version 1)", with: "(version 99)")

        root.removeFileWrapper(manifest)
        root.addRegularFile(withContents: Data(text.utf8),
                            preferredFilename: "manifest.sexp")

        let error = try #require(throws: Project.Error.self) {
            try Project.load(from: root.zip())
        }

        #expect(error.cause?.message == Project.Error.unsupportedVersion(99).message)
    }

    @Test
    func load_withoutInstruments_hasNone() throws {
        let root = try Project().save().unzip()

        try root.removeFileWrapper(#require(root.fileWrappers?["instruments"]))

        #expect(try Project.load(from: root.zip()).instruments.isEmpty)
    }

    @Test
    func removeInstrument() throws {
        let instrument = try #require(Instrument(name: "Ocarina"))
        let instrumentID = InstrumentID()
        var project = Project()

        project.updateInstrument(instrument, for: instrumentID)

        let removed = project.removeInstrument(instrumentID)
        let removedAgain = project.removeInstrument(instrumentID)

        #expect(removed == instrument)
        #expect(removedAgain == nil)
        #expect(project.instruments.isEmpty)
    }

    @Test
    func removeTemplate() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(mc))))
        var project = Project()

        _ = project.updateTemplate(tmpl)
        let removed = try project.removeTemplate(tmpl.templateID)

        #expect(removed == tmpl)
        #expect(project.templates.isEmpty)
    }

    @Test
    func removeTemplate_locked_throws() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        var tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(mc))))
        var project = Project()

        tmpl.isLocked = true
        _ = project.updateTemplate(tmpl)

        let error = #expect(throws: Project.Error.self) {
            try project.removeTemplate(tmpl.templateID)
        }

        guard case let .templateIsLocked(templateID) = error
        else { Issue.record("Expected templateIsLocked, got \(String(describing: error))"); return }

        #expect(templateID == tmpl.templateID)
        #expect(project.fetchTemplate(tmpl.templateID) == tmpl)
    }

    @Test
    func removeTemplate_missing() throws {
        var project = Project()
        let id = TemplateID()

        #expect(try project.removeTemplate(id) == nil)
    }

    @Test
    func removeUnreadableWork() throws {
        let work = Work(name: "Unreadable")
        var project = Project()

        project.updateWork(work)

        let root = try project.save().unzip()

        try rewriteFile(root, ["works", "\(work.workID.stringValue).sexp"]) {
            $0.replacingOccurrences(of: "(version \(Work.currentVersion))", with: "(version 3)")
        }

        var loaded = try Project.load(from: root.zip())

        #expect(loaded.removeUnreadableWork(work.workID)?.workID == work.workID)
        #expect(loaded.removeUnreadableWork(work.workID) == nil)
        #expect(loaded.unreadableWorks.isEmpty)
        #expect(try Project.load(from: loaded.save()).unreadableWorks.isEmpty)
    }

    @Test
    func removeWork() throws {
        let work = Work(name: "Concerto")
        var project = Project()

        _ = project.updateWork(work)
        let removed = try project.removeWork(work.workID)

        #expect(removed == work)
        #expect(project.works.isEmpty)
    }

    @Test
    func removeWork_locked_throws() {
        var work = Work(name: "Concerto")
        var project = Project()

        work.isLocked = true
        _ = project.updateWork(work)

        let error = #expect(throws: Project.Error.self) {
            try project.removeWork(work.workID)
        }

        guard case let .workIsLocked(workID) = error
        else { Issue.record("Expected workIsLocked, got \(String(describing: error))"); return }

        #expect(workID == work.workID)
        #expect(project.fetchWork(work.workID) == work)
    }

    @Test
    func removeWork_missing() throws {
        var project = Project()
        let id = WorkID()

        #expect(try project.removeWork(id) == nil)
    }

    @Test
    func save_roundTripsInstruments() throws {
        var viola = InstrumentCatalog.Entry.viola.instrument()
        let violaID = InstrumentID()
        let other = try #require(Instrument(name: "Theorbo", shortName: "Thb."))
        let otherID = InstrumentID()
        var project = Project()

        viola.rename(to: "Viola d’amore")
        viola.profile.clefs = [.alto]

        project.updateInstrument(viola, for: violaID)
        project.updateInstrument(other, for: otherID)

        let replaced = project.updateInstrument(other, for: otherID)

        #expect(replaced)

        let loaded = try Project.load(from: project.save())

        #expect(loaded.instruments == [violaID: viola, otherID: other])
        #expect(loaded.fetchInstrument(violaID)?.origin?.catalogID == "viola")
        #expect(loaded.fetchInstrument(violaID)?.isEdited == true)
    }

    @Test
    func updateInstrument_existing() throws {
        let original = try #require(Instrument(name: "Ocarina"))
        let replacement = try #require(Instrument(name: "Theorbo"))
        let instrumentID = InstrumentID()
        var project = Project()

        project.updateInstrument(original, for: instrumentID)

        let replaced = project.updateInstrument(replacement, for: instrumentID)

        #expect(replaced)
        #expect(project.instruments == [instrumentID: replacement])
    }

    @Test
    func updateTemplate_existing() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(mc))))
        var project = Project()

        _ = project.updateTemplate(tmpl)

        let replaced = project.updateTemplate(tmpl)

        #expect(replaced)
    }

    @Test
    func updateTemplate_new() throws {
        let mc = try #require(MarkovChain<Template.State<ScoreTime, Pitch>>())
        let tmpl = Template(name: "My Template", content: .standardScore(Template.Model(chains: .joint(mc))))
        var project = Project()

        let inserted = project.updateTemplate(tmpl)

        #expect(!inserted)
    }

    @Test
    func updateWork_existing() {
        let work = Work(name: "My Work")
        var project = Project()

        _ = project.updateWork(work)

        let replaced = project.updateWork(work)

        #expect(replaced)
    }

    @Test
    func updateWork_new() {
        let work = Work(name: "My Work")
        var project = Project()

        let inserted = project.updateWork(work)

        #expect(!inserted)
    }
}

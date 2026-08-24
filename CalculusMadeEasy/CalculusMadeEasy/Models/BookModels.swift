import Foundation

struct Chapter: Identifiable, Hashable {
    let id: String
    let number: String
    let title: String
    let summary: String
    let sections: [ChapterSection]
    let htmlFileName: String

    var displayTitle: String {
        if number.isEmpty { return title }
        return "\(number). \(title)"
    }

    var hasOriginalExercises: Bool {
        sections.contains { $0.id.hasPrefix("ex-") }
    }
}

struct ChapterSection: Identifiable, Hashable {
    let id: String
    let title: String
    let anchor: String?
}

struct PracticeProblem: Identifiable, Hashable, Codable {
    let id: String
    let chapterID: String
    let sectionID: String
    let sectionTitle: String
    let number: Int
    let title: String
    let promptHTML: String
    let answerHTML: String
    let explanationHTML: String
    let source: String

    var isOriginal: Bool { source == "original" }
}

struct IndexEntry: Identifiable, Hashable {
    let id: String
    let term: String
    let locations: [IndexLocation]
}

struct IndexLocation: Identifiable, Hashable {
    let id: String
    let chapterID: String
    let anchor: String?
    let note: String

    init(chapterID: String, anchor: String? = nil, note: String = "") {
        self.id = "\(chapterID)#\(anchor ?? "")-\(note)"
        self.chapterID = chapterID
        self.anchor = anchor
        self.note = note
    }
}

enum AppTab: Hashable {
    case contents
    case practice
    case index
}

enum AppRoute: Hashable {
    case chapter(id: String, anchor: String?)
    case practiceChapter(id: String)
    case problem(id: String)
}

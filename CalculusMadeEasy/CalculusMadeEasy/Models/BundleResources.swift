import Foundation

enum BundleResources {
    static func chapterHTML(id: String) -> URL? {
        Bundle.main.url(forResource: id, withExtension: "html", subdirectory: "Resources/Chapters")
            ?? Bundle.main.url(forResource: id, withExtension: "html")
    }

    static func practiceJSON() -> URL? {
        Bundle.main.url(forResource: "practice", withExtension: "json", subdirectory: "Resources")
            ?? Bundle.main.url(forResource: "practice", withExtension: "json")
    }

    /// Directory that contains `KaTeX/`, `Figures/`, and `Chapters/`.
    static func bookRoot() -> URL {
        if let chapter = chapterHTML(id: "prologue") {
            return chapter.deletingLastPathComponent().deletingLastPathComponent()
        }
        return Bundle.main.resourceURL ?? Bundle.main.bundleURL
    }
}

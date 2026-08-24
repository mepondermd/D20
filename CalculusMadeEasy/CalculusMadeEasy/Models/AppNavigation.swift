import SwiftUI
import Combine

@MainActor
final class AppNavigation: ObservableObject {
    @Published var tab: AppTab = .contents
    @Published var contentsPath: [AppRoute] = []
    @Published var practicePath: [AppRoute] = []
    @Published var indexPath: [AppRoute] = []
    @Published var pendingPracticeChapterID: String?
    @Published var pendingScrollAnchor: String?

    func handle(url: URL) {
        guard url.scheme == "cme" else { return }
        let host = url.host ?? ""
        let path = url.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        let anchor = url.fragment

        switch host {
        case "toc":
            tab = .contents
            contentsPath = []
        case "index":
            tab = .index
            indexPath = []
        case "practice":
            tab = .practice
            practicePath = []
            if !path.isEmpty {
                pendingPracticeChapterID = path
                practicePath = [.practiceChapter(id: path)]
            }
        case "chapter":
            tab = .contents
            if !path.isEmpty {
                pendingScrollAnchor = anchor
                contentsPath = [.chapter(id: path, anchor: anchor)]
            }
        case "problem":
            tab = .practice
            if !path.isEmpty {
                practicePath = [.problem(id: path)]
            }
        default:
            break
        }
    }

    func openChapter(_ id: String, anchor: String? = nil, from tab: AppTab = .contents) {
        pendingScrollAnchor = anchor
        let route = AppRoute.chapter(id: id, anchor: anchor)
        switch tab {
        case .contents:
            self.tab = .contents
            contentsPath.append(route)
        case .index:
            self.tab = .index
            indexPath.append(route)
        case .practice:
            self.tab = .practice
            practicePath.append(route)
        }
    }

    func openPractice(chapterID: String) {
        tab = .practice
        pendingPracticeChapterID = chapterID
        practicePath = [.practiceChapter(id: chapterID)]
    }

    func openProblem(_ id: String) {
        tab = .practice
        practicePath.append(.problem(id: id))
    }
}

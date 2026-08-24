import SwiftUI

struct TableOfContentsView: View {
    @EnvironmentObject private var navigation: AppNavigation
    @State private var query = ""

    private var filtered: [Chapter] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return BookLibrary.chapters }
        return BookLibrary.chapters.filter { chapter in
            chapter.displayTitle.localizedCaseInsensitiveContains(q)
                || chapter.summary.localizedCaseInsensitiveContains(q)
                || chapter.sections.contains { $0.title.localizedCaseInsensitiveContains(q) }
        }
    }

    var body: some View {
        List {
            header
            ForEach(filtered) { chapter in
                Section {
                    NavigationLink(value: AppRoute.chapter(id: chapter.id, anchor: nil)) {
                        VStack(alignment: .leading, spacing: 6) {
                            Text(chapter.displayTitle)
                                .font(.headline)
                            Text(chapter.summary)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                    ForEach(chapter.sections) { section in
                        NavigationLink(value: AppRoute.chapter(id: chapter.id, anchor: section.anchor)) {
                            HStack {
                                Image(systemName: "arrow.turn.down.right")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                                Text(section.title)
                                Spacer()
                            }
                            .font(.subheadline)
                        }
                    }
                    NavigationLink(value: AppRoute.practiceChapter(id: chapter.id)) {
                        Label("Practice this chapter", systemImage: "pencil.and.outline")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                }
            }
        }
        .navigationTitle("Contents")
        .searchable(text: $query, prompt: "Find a chapter or section")
        .navigationDestination(for: AppRoute.self, destination: RouteDestination.init)
    }

    private var header: some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text(BookLibrary.title)
                    .font(.largeTitle.bold())
                Text("by \(BookLibrary.author)")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                Text(BookLibrary.proverb)
                    .italic()
                Text(BookLibrary.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(BookLibrary.editionNote)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            .padding(.vertical, 8)
        }
    }
}

struct RouteDestination: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .chapter(let id, let anchor):
            if let chapter = BookLibrary.chapter(id: id) {
                ChapterReaderView(chapter: chapter, initialAnchor: anchor)
            } else {
                ContentUnavailableView("Missing chapter", systemImage: "book.closed")
            }
        case .practiceChapter(let id):
            PracticeChapterView(chapterID: id)
        case .problem(let id):
            if let problem = PracticeStore.shared.problem(id: id) {
                PracticeProblemView(problem: problem)
            } else {
                ContentUnavailableView("Missing problem", systemImage: "questionmark.circle")
            }
        }
    }
}

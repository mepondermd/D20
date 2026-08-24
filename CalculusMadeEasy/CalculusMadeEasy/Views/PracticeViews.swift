import SwiftUI

struct PracticeRootView: View {
    var body: some View {
        List {
            Section {
                Text("Each chapter has drills with answers and explanations. Original exercises from the 1914 book are marked as such; extra problems check the ideas of each section.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(BookLibrary.chapters) { chapter in
                let count = PracticeStore.shared.problems(forChapter: chapter.id).count
                NavigationLink(value: AppRoute.practiceChapter(id: chapter.id)) {
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(chapter.displayTitle)
                                .font(.headline)
                            Text(chapter.sections.map(\.title).joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .lineLimit(2)
                        }
                        Spacer()
                        Text("\(count)")
                            .font(.subheadline.monospacedDigit())
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.accentColor.opacity(0.12), in: Capsule())
                    }
                    .padding(.vertical, 4)
                }
            }
        }
        .navigationTitle("Practice")
        .navigationDestination(for: AppRoute.self, destination: RouteDestination.init)
    }
}

struct PracticeChapterView: View {
    let chapterID: String

    private var chapter: Chapter? { BookLibrary.chapter(id: chapterID) }

    var body: some View {
        List {
            if let chapter {
                Section {
                    Text(chapter.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    NavigationLink(value: AppRoute.chapter(id: chapter.id, anchor: nil)) {
                        Label("Read this chapter", systemImage: "book")
                    }
                }
            }
            ForEach(PracticeStore.shared.groupedSections(forChapter: chapterID), id: \.title) { group in
                Section(group.title) {
                    ForEach(group.items) { problem in
                        NavigationLink(value: AppRoute.problem(id: problem.id)) {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(problem.title)
                                        .font(.headline)
                                    Spacer()
                                    Text(problem.isOriginal ? "1914" : "Extra")
                                        .font(.caption2.weight(.semibold))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(
                                            (problem.isOriginal ? Color.accentColor : Color.orange).opacity(0.15),
                                            in: Capsule()
                                        )
                                }
                                Text(plainPreview(problem.promptHTML))
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(3)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
            }
        }
        .navigationTitle(chapter?.displayTitle ?? "Practice")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct PracticeProblemView: View {
    let problem: PracticeProblem
    @State private var showAnswer = false
    @State private var showExplanation = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text(problem.sectionTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.accentColor)
                    Spacer()
                    Text(problem.isOriginal ? "Original exercise" : "Extra drill")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Text(problem.title)
                    .font(.title2.bold())

                card("Problem") {
                    SizingMathHTMLView(html: problem.promptHTML)
                }

                disclosure("Show answer", isOn: $showAnswer) {
                    card("Answer") {
                        SizingMathHTMLView(html: problem.answerHTML)
                    }
                }

                disclosure("Show explanation", isOn: $showExplanation) {
                    card("Explanation") {
                        SizingMathHTMLView(html: problem.explanationHTML)
                    }
                }

                if let chapter = BookLibrary.chapter(id: problem.chapterID) {
                    NavigationLink(value: AppRoute.chapter(id: chapter.id, anchor: nil)) {
                        Label("Review \(chapter.displayTitle)", systemImage: "book")
                    }
                    .buttonStyle(.bordered)
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Practice")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func disclosure<Content: View>(_ title: String, isOn: Binding<Bool>, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation { isOn.wrappedValue.toggle() }
            } label: {
                HStack {
                    Text(title)
                        .font(.headline)
                    Spacer()
                    Image(systemName: isOn.wrappedValue ? "chevron.up" : "chevron.down")
                }
            }
            .buttonStyle(.borderedProminent)
            if isOn.wrappedValue {
                content()
            }
        }
    }

    private func card<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content()
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private func plainPreview(_ html: String) -> String {
    var text = html
    text = text.replacingOccurrences(of: "<[^>]+>", with: " ", options: .regularExpression)
    text = text.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
    return text.trimmingCharacters(in: .whitespacesAndNewlines)
}

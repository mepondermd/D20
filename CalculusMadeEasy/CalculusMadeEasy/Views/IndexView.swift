import SwiftUI

struct IndexView: View {
    @State private var query = ""

    private var groups: [(letter: String, entries: [IndexEntry])] {
        let source = BookIndex.entries(matching: query)
        let dict = Dictionary(grouping: source) { entry -> String in
            let folded = entry.term.folding(options: .diacriticInsensitive, locale: .current).uppercased()
            guard let scalar = folded.unicodeScalars.first else { return "#" }
            return CharacterSet.letters.contains(scalar) ? String(Character(scalar)) : "#"
        }
        return dict.keys.sorted().map { key in
            (key, dict[key]!.sorted { $0.term.localizedCaseInsensitiveCompare($1.term) == .orderedAscending })
        }
    }

    var body: some View {
        List {
            Section {
                Text("Tap a page reference to jump into the book. Terms follow Thompson’s 1914 index, with extra entries for the practice sections.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(groups, id: \.letter) { group in
                Section(group.letter) {
                    ForEach(group.entries) { entry in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(entry.term)
                                .font(.headline)
                            ForEach(entry.locations) { location in
                                if let chapter = BookLibrary.chapter(id: location.chapterID) {
                                    NavigationLink(value: AppRoute.chapter(id: location.chapterID, anchor: location.anchor)) {
                                        HStack(alignment: .firstTextBaseline) {
                                            Text(chapter.displayTitle)
                                            Spacer()
                                            if !location.note.isEmpty {
                                                Text(location.note)
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Image(systemName: "arrow.up.right")
                                                .font(.caption2)
                                                .foregroundStyle(.tertiary)
                                        }
                                        .font(.subheadline)
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .navigationTitle("Index")
        .searchable(text: $query, prompt: "Search the index")
        .navigationDestination(for: AppRoute.self, destination: RouteDestination.init)
    }
}

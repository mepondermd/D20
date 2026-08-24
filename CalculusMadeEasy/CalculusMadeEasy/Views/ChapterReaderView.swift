import SwiftUI

struct ChapterReaderView: View {
    let chapter: Chapter
    var initialAnchor: String?
    @EnvironmentObject private var navigation: AppNavigation
    @State private var anchor: String?

    var body: some View {
        ChapterWebView(chapter: chapter, anchor: anchor) { url in
            navigation.handle(url: url)
        }
        .background(Color("ReaderBackground").ignoresSafeArea())
        .navigationTitle(chapter.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                    if let previous = BookLibrary.chapter(before: chapter.id) {
                        goToChapter(previous.id)
                    }
                } label: {
                    Label("Previous", systemImage: "chevron.left")
                }
                .disabled(BookLibrary.chapter(before: chapter.id) == nil)
                Spacer()
                Button {
                    navigation.openPractice(chapterID: chapter.id)
                } label: {
                    Label("Practice", systemImage: "pencil.and.outline")
                }
                Spacer()
                Button {
                    if let next = BookLibrary.chapter(after: chapter.id) {
                        goToChapter(next.id)
                    }
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .disabled(BookLibrary.chapter(after: chapter.id) == nil)
            }
        }
        .onAppear {
            anchor = initialAnchor ?? navigation.pendingScrollAnchor
            navigation.pendingScrollAnchor = nil
        }
    }

    private func goToChapter(_ id: String) {
        let route = AppRoute.chapter(id: id, anchor: nil)
        switch navigation.tab {
        case .contents:
            replaceLast(in: &navigation.contentsPath, with: route)
        case .index:
            replaceLast(in: &navigation.indexPath, with: route)
        case .practice:
            replaceLast(in: &navigation.practicePath, with: route)
        }
    }

    private func replaceLast(in path: inout [AppRoute], with route: AppRoute) {
        if path.isEmpty {
            path = [route]
        } else {
            path[path.count - 1] = route
        }
    }
}

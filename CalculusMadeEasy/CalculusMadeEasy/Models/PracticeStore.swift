import Foundation

@MainActor
final class PracticeStore: ObservableObject {
    static let shared = PracticeStore()

    let problems: [PracticeProblem]

    private init() {
        problems = Self.load()
    }

    private static func load() -> [PracticeProblem] {
        guard let url = BundleResources.practiceJSON() else {
            assertionFailure("practice.json missing from bundle")
            return []
        }
        do {
            let data = try Data(contentsOf: url)
            return try JSONDecoder().decode([PracticeProblem].self, from: data)
        } catch {
            assertionFailure("Failed to decode practice.json: \(error)")
            return []
        }
    }

    func problems(forChapter id: String) -> [PracticeProblem] {
        problems.filter { $0.chapterID == id }
    }

    func problem(id: String) -> PracticeProblem? {
        problems.first { $0.id == id }
    }

    func groupedSections(forChapter id: String) -> [(title: String, items: [PracticeProblem])] {
        let items = problems(forChapter: id)
        var order: [String] = []
        var buckets: [String: [PracticeProblem]] = [:]
        for problem in items {
            if buckets[problem.sectionID] == nil {
                order.append(problem.sectionID)
            }
            buckets[problem.sectionID, default: []].append(problem)
        }
        return order.compactMap { key in
            guard let group = buckets[key] else { return nil }
            return (group.first?.sectionTitle ?? key, group)
        }
    }
}

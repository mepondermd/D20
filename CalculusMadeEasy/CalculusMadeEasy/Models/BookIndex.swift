import Foundation

enum BookIndex {
    static let entries: [IndexEntry] = [
        term("Acceleration", [
            loc("chapter-07", note: "second derived function"),
            loc("chapter-08", note: "when time varies")
        ]),
        term("Added constants", [loc("chapter-05", "addconst")]),
        term("Angle of slope", [loc("chapter-10", "slope")]),
        term("Area under a curve", [loc("chapter-19", "limits")]),
        term("Binomial theorem", [
            loc("chapter-04", note: "expanding (x + dx)ⁿ"),
            loc("chapter-14", "binomtheo")
        ]),
        term("Chain of coefficients", [loc("chapter-09")]),
        term("Compound interest", [loc("chapter-14")]),
        term("Constant of integration", [
            loc("chapter-17", "constant"),
            loc("chapter-18", "revdif")
        ]),
        term("Constants, added", [loc("chapter-05", "addconst")]),
        term("Constants, multiplied", [loc("chapter-05", "diffrule2")]),
        term("Cooling, Newton's law of", [loc("chapter-14b")]),
        term("Cosine, derivative of", [loc("chapter-15", "differcos")]),
        term("Curvature", [loc("chapter-12")]),
        term("d, meaning of", [loc("chapter-01")]),
        term("Definite integral", [loc("chapter-19", "limits")]),
        term("Derived function", [
            loc("chapter-03", "notation"),
            loc("chapter-07")
        ]),
        term("Die-away curve", [loc("chapter-14b")]),
        term("Differential coefficient", [
            loc("chapter-03"),
            loc("chapter-10", "slope")
        ]),
        term("Differential equations", [loc("chapter-21")]),
        term("Differentials", [loc("chapter-02", "smallness")]),
        term("Dodge, substitution", [loc("chapter-09", "dodge")]),
        term("ε (epsilon), the base", [loc("chapter-14", "diffexp")]),
        term("Exponential function", [loc("chapter-14", "diffexp")]),
        term("Exercises I (powers)", [loc("chapter-04", "ex1")]),
        term("Exercises II (constants)", [loc("chapter-05")]),
        term("Exercises III (products)", [loc("chapter-06")]),
        term("Exercises IV (successive)", [loc("chapter-07")]),
        term("Exercises V (time)", [loc("chapter-08")]),
        term("Exercises VI–VII (dodge)", [loc("chapter-09", "ex6")]),
        term("Exercises VIII (slope)", [loc("chapter-10")]),
        term("Exercises IX (maxima)", [loc("chapter-11")]),
        term("Exercises X (curvature)", [loc("chapter-12", "ex10")]),
        term("Exercises XI (fractions)", [loc("chapter-13")]),
        term("Exercises XII (exponential)", [loc("chapter-14")]),
        term("Exercises XIII (die-away)", [loc("chapter-14b")]),
        term("Exercises XIV (trig)", [loc("chapter-15")]),
        term("Exercises XV (partial)", [loc("chapter-16")]),
        term("Exercises XVI (integrals)", [loc("chapter-17")]),
        term("Exercises XVII (reverse)", [loc("chapter-18")]),
        term("Exercises XVIII (areas)", [loc("chapter-19")]),
        term("Exercises XIX (dodges)", [loc("chapter-20")]),
        term("First principles", [loc("chapter-04", "diffexample")]),
        term("Function", [loc("chapter-03", "function")]),
        term("Geometric meaning of dy/dx", [loc("chapter-10", "slope")]),
        term("Growth, organic", [loc("chapter-14")]),
        term("Independent variable", [loc("chapter-03", "indvar")]),
        term("Inflection, point of", [loc("chapter-12")]),
        term("Integral, meaning of", [loc("chapter-01"), loc("chapter-17")]),
        term("Integration by parts", [loc("chapter-20", "intparts")]),
        term("Integration, reverse of differentiation", [loc("chapter-18", "revdif")]),
        term("Limits of integration", [loc("chapter-19", "limits")]),
        term("Logarithmic differentiation", [loc("chapter-14", "differlog")]),
        term("Logarithms, natural", [loc("chapter-14", "differlog")]),
        term("Maxima and minima", [loc("chapter-11")]),
        term("Multiplied constants", [loc("chapter-05", "diffrule2")]),
        term("Partial differentiation", [loc("chapter-16", "partialdiff")]),
        term("Partial fractions", [
            loc("chapter-13", "partfracs2"),
            loc("chapter-20", "partfracs")
        ]),
        term("Power rule", [loc("chapter-04", "multipow")]),
        term("Product rule", [loc("chapter-06", "differprod")]),
        term("Prologue", [loc("prologue")]),
        term("Quotient rule", [loc("chapter-06")]),
        term("Rates (when time varies)", [loc("chapter-08")]),
        term("Second derived function", [loc("chapter-07")]),
        term("Second order of smallness", [loc("chapter-02", "smallness")]),
        term("Sine, derivative of", [loc("chapter-15", "differsin")]),
        term("Slope of a curve", [loc("chapter-10", "slope")]),
        term("Smallness, degrees of", [loc("chapter-02", "smallness")]),
        term("Standard forms, table of", [loc("standard-forms")]),
        term("Substitution dodge", [loc("chapter-09", "dodge")]),
        term("Successive differentiation", [loc("chapter-07")]),
        term("Sum of little bits", [loc("chapter-01"), loc("chapter-17")]),
        term("Sums and differences, rule for", [loc("chapter-06", "sumdiffer")]),
        term("Tangent to a curve", [loc("chapter-10", "slope")]),
        term("Time as independent variable", [loc("chapter-03", "indvar"), loc("chapter-08")]),
        term("Time-constant", [loc("chapter-14b")]),
        term("Velocity", [loc("chapter-08")]),
        term("∫ (long S)", [loc("chapter-01"), loc("chapter-17")])
    ]

    private static func term(_ name: String, _ locations: [IndexLocation]) -> IndexEntry {
        IndexEntry(id: name, term: name, locations: locations)
    }

    private static func loc(_ chapterID: String, _ anchor: String? = nil, note: String = "") -> IndexLocation {
        IndexLocation(chapterID: chapterID, anchor: anchor, note: note)
    }

    static func entries(matching query: String) -> [IndexEntry] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return entries }
        return entries.filter { $0.term.localizedCaseInsensitiveContains(q) }
    }

    static var grouped: [(letter: String, entries: [IndexEntry])] {
        let groups = Dictionary(grouping: entries) { entry -> String in
            let first = entry.term.folding(options: .diacriticInsensitive, locale: .current)
                .uppercased()
            guard let ch = first.unicodeScalars.first else { return "#" }
            return CharacterSet.letters.contains(ch) ? String(ch) : "#"
        }
        return groups.keys.sorted().map { letter in
            (letter, groups[letter]!.sorted { $0.term.localizedCaseInsensitiveCompare($1.term) == .orderedAscending })
        }
    }
}

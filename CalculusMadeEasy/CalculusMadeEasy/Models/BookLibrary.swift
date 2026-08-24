import Foundation

enum BookLibrary {
    static let title = "Calculus Made Easy"
    static let author = "Silvanus P. Thompson"
    static let subtitle = "Being a very-simplest introduction to those beautiful methods of reckoning which are generally called by the terrifying names of the Differential Calculus and the Integral Calculus."
    static let proverb = "What one fool can do, another can."
    static let editionNote = "Second edition, enlarged (1914). Public domain. Practice explanations are original to this app."

    static let chapters: [Chapter] = [
        Chapter(
            id: "prologue",
            number: "",
            title: "Prologue",
            summary: "Thompson invites the reader to learn the easy calculus tricks without the usual terrors.",
            sections: [
                ChapterSection(id: "invitation", title: "The invitation", anchor: nil)
            ],
            htmlFileName: "prologue.html"
        ),
        Chapter(
            id: "chapter-01",
            number: "I",
            title: "To Deliver You From The Preliminary Terrors",
            summary: "The symbols d and ∫ simply mean “a little bit of” and “the sum of.”",
            sections: [
                ChapterSection(id: "symbol-d", title: "The symbol d", anchor: nil),
                ChapterSection(id: "symbol-int", title: "The symbol ∫", anchor: nil)
            ],
            htmlFileName: "chapter-01.html"
        ),
        Chapter(
            id: "chapter-02",
            number: "II",
            title: "On Different Degrees of Smallness",
            summary: "Why (dx)² may be discarded, while x·dx must be kept.",
            sections: [
                ChapterSection(id: "orders", title: "Degrees of smallness", anchor: "smallness"),
                ChapterSection(id: "differentials", title: "Differentials", anchor: "figure1")
            ],
            htmlFileName: "chapter-02.html"
        ),
        Chapter(
            id: "chapter-03",
            number: "III",
            title: "On Relative Growings",
            summary: "The useful result is the ratio dy/dx, the differential coefficient.",
            sections: [
                ChapterSection(id: "growings", title: "Relative growings", anchor: nil),
                ChapterSection(id: "function", title: "Functions", anchor: "function"),
                ChapterSection(id: "independent", title: "Independent variable", anchor: "indvar"),
                ChapterSection(id: "notation", title: "Notation", anchor: "notation")
            ],
            htmlFileName: "chapter-03.html"
        ),
        Chapter(
            id: "chapter-04",
            number: "IV",
            title: "Simplest Cases",
            summary: "From first principles, differentiating xⁿ gives n xⁿ⁻¹.",
            sections: [
                ChapterSection(id: "case-x2", title: "Case y = x²", anchor: "diffexample"),
                ChapterSection(id: "power-rule", title: "The power rule", anchor: "multipow"),
                ChapterSection(id: "ex-i", title: "Exercises I", anchor: "ex1")
            ],
            htmlFileName: "chapter-04.html"
        ),
        Chapter(
            id: "chapter-05",
            number: "V",
            title: "Next Stage. What to do with Constants",
            summary: "Added constants vanish; multiplied constants remain as factors.",
            sections: [
                ChapterSection(id: "added", title: "Added constants", anchor: "addconst"),
                ChapterSection(id: "multiplied", title: "Multiplied constants", anchor: "diffrule2"),
                ChapterSection(id: "ex-ii", title: "Exercises II", anchor: nil)
            ],
            htmlFileName: "chapter-05.html"
        ),
        Chapter(
            id: "chapter-06",
            number: "VI",
            title: "Sums, Differences, Products and Quotients",
            summary: "The four everyday rules, including the product and quotient rules.",
            sections: [
                ChapterSection(id: "sums", title: "Sums and differences", anchor: "sumdiffer"),
                ChapterSection(id: "products", title: "Products", anchor: "differprod"),
                ChapterSection(id: "quotients", title: "Quotients", anchor: "examples2"),
                ChapterSection(id: "ex-iii", title: "Exercises III", anchor: nil)
            ],
            htmlFileName: "chapter-06.html"
        ),
        Chapter(
            id: "chapter-07",
            number: "VII",
            title: "Successive Differentiation",
            summary: "Second and third derived functions — acceleration, and the curvature of a graph.",
            sections: [
                ChapterSection(id: "second", title: "Second derived functions", anchor: nil),
                ChapterSection(id: "ex-iv", title: "Exercises IV", anchor: nil)
            ],
            htmlFileName: "chapter-07.html"
        ),
        Chapter(
            id: "chapter-08",
            number: "VIII",
            title: "When Time Varies",
            summary: "If the independent variable is time, dy/dt is a rate — velocity, then acceleration.",
            sections: [
                ChapterSection(id: "velocity", title: "Velocity and acceleration", anchor: nil),
                ChapterSection(id: "ex-v", title: "Exercises V", anchor: nil)
            ],
            htmlFileName: "chapter-08.html"
        ),
        Chapter(
            id: "chapter-09",
            number: "IX",
            title: "Introducing a Useful Dodge",
            summary: "The substitution dodge (chain rule) and chains of differential coefficients.",
            sections: [
                ChapterSection(id: "dodge", title: "The substitution dodge", anchor: "dodge"),
                ChapterSection(id: "ex-vi", title: "Exercises VI", anchor: "ex6"),
                ChapterSection(id: "chain", title: "Chains of coefficients", anchor: nil),
                ChapterSection(id: "ex-vii", title: "Exercises VII", anchor: nil)
            ],
            htmlFileName: "chapter-09.html"
        ),
        Chapter(
            id: "chapter-10",
            number: "X",
            title: "Geometrical Meaning of Differentiation",
            summary: "dy/dx is the slope of the tangent to the curve.",
            sections: [
                ChapterSection(id: "slope", title: "Slope of a curve", anchor: "slope"),
                ChapterSection(id: "ex-viii", title: "Exercises VIII", anchor: nil)
            ],
            htmlFileName: "chapter-10.html"
        ),
        Chapter(
            id: "chapter-11",
            number: "XI",
            title: "Maxima and Minima",
            summary: "Where the slope is zero, a graph may reach a top or a bottom.",
            sections: [
                ChapterSection(id: "maxmin", title: "Maxima and minima", anchor: nil),
                ChapterSection(id: "ex-ix", title: "Exercises IX", anchor: nil)
            ],
            htmlFileName: "chapter-11.html"
        ),
        Chapter(
            id: "chapter-12",
            number: "XII",
            title: "Curvature of Curves",
            summary: "The second derivative tells how a curve is bending.",
            sections: [
                ChapterSection(id: "curvature", title: "Curvature and inflection", anchor: nil),
                ChapterSection(id: "ex-x", title: "Exercises X", anchor: "ex10")
            ],
            htmlFileName: "chapter-12.html"
        ),
        Chapter(
            id: "chapter-13",
            number: "XIII",
            title: "Other Useful Dodges",
            summary: "Partial fractions and other algebraic rearrangements that make calculus easier.",
            sections: [
                ChapterSection(id: "partial-fractions", title: "Partial fractions", anchor: "partfracs2"),
                ChapterSection(id: "ex-xi", title: "Exercises XI", anchor: nil)
            ],
            htmlFileName: "chapter-13.html"
        ),
        Chapter(
            id: "chapter-14",
            number: "XIV (a)",
            title: "On True Compound Interest and the Law of Organic Growth",
            summary: "The number ε, the exponential, and the natural logarithm.",
            sections: [
                ChapterSection(id: "exponential", title: "Compound interest and ε", anchor: "diffexp"),
                ChapterSection(id: "log", title: "Logarithmic differentiation", anchor: "differlog"),
                ChapterSection(id: "ex-xii", title: "Exercises XII", anchor: nil)
            ],
            htmlFileName: "chapter-14.html"
        ),
        Chapter(
            id: "chapter-14b",
            number: "XIV (b)",
            title: "The Die-away Curve",
            summary: "Exponential decay, cooling, and the time-constant.",
            sections: [
                ChapterSection(id: "die-away", title: "The die-away curve", anchor: nil),
                ChapterSection(id: "ex-xiii", title: "Exercises XIII", anchor: nil)
            ],
            htmlFileName: "chapter-14b.html"
        ),
        Chapter(
            id: "chapter-15",
            number: "XV",
            title: "How to Deal with Sines and Cosines",
            summary: "Differentiating trigonometric functions from first principles and by rule.",
            sections: [
                ChapterSection(id: "trig", title: "Sines and cosines", anchor: "differsin"),
                ChapterSection(id: "ex-xiv", title: "Exercises XIV", anchor: nil)
            ],
            htmlFileName: "chapter-15.html"
        ),
        Chapter(
            id: "chapter-16",
            number: "XVI",
            title: "Partial Differentiation",
            summary: "When a quantity depends on more than one independent variable.",
            sections: [
                ChapterSection(id: "partial", title: "Partial derivatives", anchor: "partialdiff"),
                ChapterSection(id: "ex-xv", title: "Exercises XV", anchor: nil)
            ],
            htmlFileName: "chapter-16.html"
        ),
        Chapter(
            id: "chapter-17",
            number: "XVII",
            title: "Integration",
            summary: "∫ is the summing of all the little bits — the reverse idea of d.",
            sections: [
                ChapterSection(id: "summing", title: "Summing the bits", anchor: "constant"),
                ChapterSection(id: "ex-xvi", title: "Exercises XVI", anchor: nil)
            ],
            htmlFileName: "chapter-17.html"
        ),
        Chapter(
            id: "chapter-18",
            number: "XVIII",
            title: "Integrating as the Reverse of Differentiating",
            summary: "If you know the derived function, you can recover the original (plus C).",
            sections: [
                ChapterSection(id: "reverse", title: "Reverse of differentiating", anchor: "revdif"),
                ChapterSection(id: "ex-xvii", title: "Exercises XVII", anchor: nil)
            ],
            htmlFileName: "chapter-18.html"
        ),
        Chapter(
            id: "chapter-19",
            number: "XIX",
            title: "On Finding Areas by Integrating",
            summary: "A definite integral adds strips of area between limits a and b.",
            sections: [
                ChapterSection(id: "areas", title: "Areas as definite integrals", anchor: "limits"),
                ChapterSection(id: "ex-xviii", title: "Exercises XVIII", anchor: nil)
            ],
            htmlFileName: "chapter-19.html"
        ),
        Chapter(
            id: "chapter-20",
            number: "XX",
            title: "Dodges, Pitfalls, and Triumphs",
            summary: "Integration by parts, substitutions, and the usual traps.",
            sections: [
                ChapterSection(id: "dodges", title: "Useful dodges", anchor: "intparts"),
                ChapterSection(id: "pitfalls", title: "Pitfalls", anchor: "moreexamples"),
                ChapterSection(id: "ex-xix", title: "Exercises XIX", anchor: nil)
            ],
            htmlFileName: "chapter-20.html"
        ),
        Chapter(
            id: "chapter-21",
            number: "XXI",
            title: "Finding Some Solutions",
            summary: "A first look at differential equations — finding the function that fits a relation.",
            sections: [
                ChapterSection(id: "solutions", title: "Finding some solutions", anchor: nil)
            ],
            htmlFileName: "chapter-21.html"
        ),
        Chapter(
            id: "epilogue",
            number: "",
            title: "Epilogue and Apologue",
            summary: "A short farewell, and the proverb once more.",
            sections: [
                ChapterSection(id: "closing", title: "Closing thoughts", anchor: nil)
            ],
            htmlFileName: "epilogue.html"
        ),
        Chapter(
            id: "standard-forms",
            number: "",
            title: "Table of Standard Forms",
            summary: "A compact table of derivatives and integrals for everyday functions.",
            sections: [
                ChapterSection(id: "using-table", title: "Using the table", anchor: nil)
            ],
            htmlFileName: "standard-forms.html"
        )
    ]

    static func chapter(id: String) -> Chapter? {
        chapters.first { $0.id == id }
    }

    static func index(of id: String) -> Int? {
        chapters.firstIndex { $0.id == id }
    }

    static func chapter(after id: String) -> Chapter? {
        guard let i = index(of: id), i + 1 < chapters.count else { return nil }
        return chapters[i + 1]
    }

    static func chapter(before id: String) -> Chapter? {
        guard let i = index(of: id), i > 0 else { return nil }
        return chapters[i - 1]
    }
}

#!/usr/bin/env python3
"""Build practice-problem JSON: original book exercises plus extra drills."""

from __future__ import annotations

import json
import re
from pathlib import Path

SRC = Path("/tmp/cme")
OUT = Path("/workspace/CalculusMadeEasy/CalculusMadeEasy/Resources/practice.json")

FILE_TO_CHAPTER = {
    "1.html": "chapter-01",
    "2.html": "chapter-02",
    "3.html": "chapter-03",
    "4.html": "chapter-04",
    "5.html": "chapter-05",
    "6.html": "chapter-06",
    "7.html": "chapter-07",
    "8.html": "chapter-08",
    "9.html": "chapter-09",
    "10.html": "chapter-10",
    "11.html": "chapter-11",
    "12.html": "chapter-12",
    "13.html": "chapter-13",
    "14.html": "chapter-14",
    "14b.html": "chapter-14b",
    "15.html": "chapter-15",
    "16.html": "chapter-16",
    "17.html": "chapter-17",
    "18.html": "chapter-18",
    "19.html": "chapter-19",
    "20.html": "chapter-20",
    "21.html": "chapter-21",
    "prologue.html": "prologue",
    "epilogue.html": "epilogue",
    "table.html": "standard-forms",
}

SET_META = {
    "Exercises I": ("chapter-04", "ex-i", "Exercises I — powers of x"),
    "Exercises II": ("chapter-05", "ex-ii", "Exercises II — constants"),
    "Exercises III": ("chapter-06", "ex-iii", "Exercises III — sums, products, quotients"),
    "Exercises IV": ("chapter-07", "ex-iv", "Exercises IV — successive differentiation"),
    "Exercises V": ("chapter-08", "ex-v", "Exercises V — when time varies"),
    "Exercises VI": ("chapter-09", "ex-vi", "Exercises VI — the substitution dodge"),
    "Exercises VII": ("chapter-09", "ex-vii", "Exercises VII — chains of coefficients"),
    "Exercises VIII": ("chapter-10", "ex-viii", "Exercises VIII — slope of a curve"),
    "Exercises IX": ("chapter-11", "ex-ix", "Exercises IX — maxima and minima"),
    "Exercises X": ("chapter-12", "ex-x", "Exercises X — curvature"),
    "Exercises XI": ("chapter-13", "ex-xi", "Exercises XI — partial fractions"),
    "Exercises XII": ("chapter-14", "ex-xii", "Exercises XII — exponential growth"),
    "Exercises XIII": ("chapter-14b", "ex-xiii", "Exercises XIII — the die-away curve"),
    "Exercises XIV": ("chapter-15", "ex-xiv", "Exercises XIV — sines and cosines"),
    "Exercises XV": ("chapter-16", "ex-xv", "Exercises XV — partial differentiation"),
    "Exercises XVI": ("chapter-17", "ex-xvi", "Exercises XVI — summing the bits"),
    "Exercises XVII": ("chapter-18", "ex-xvii", "Exercises XVII — reverse of differentiating"),
    "Exercises XVIII": ("chapter-19", "ex-xviii", "Exercises XVIII — areas by integrating"),
    "Exercises XIX": ("chapter-20", "ex-xix", "Exercises XIX — dodges and pitfalls"),
}

EXPLANATIONS = {
    "Exercises I": (
        "Thompson's power rule is the whole of this drill: to differentiate $x^n$, "
        "multiply by the power and then reduce the power by one, getting $nx^{n-1}$. "
        "Rewrite roots and reciprocals as fractional or negative powers first. "
        "Constants that multiply a power of the variable (including a letter such as $a$ or $q$) stay put."
    ),
    "Exercises II": (
        "An added constant disappears on differentiating, because it does not grow. "
        "A multiplied constant remains as a factor of the derived function. "
        "Rewrite the expression so the variable's power is clear, then apply the power rule. "
        "When a physical formula is given, name which quantity is varying and treat the others as constants."
    ),
    "Exercises III": (
        "Differentiate term by term for a sum or difference. For a product $uv$, use "
        "$u\\,dv/dx + v\\,du/dx$. For a quotient $u/v$, use "
        "$(v\\,du/dx - u\\,dv/dx)/v^2$. Expand first when that is easier; otherwise keep the product or quotient rule."
    ),
    "Exercises IV": (
        "The second derived function is simply the derivative of the first. "
        "Differentiate once with the ordinary rules, then differentiate the result again. "
        "A polynomial of degree $n$ has an $n$th derived function that is constant, and every higher one is zero."
    ),
    "Exercises V": (
        "If the independent variable is time $t$, then $dy/dt$ is the rate of growth of $y$ — velocity if $y$ is distance, "
        "and $d^2y/dt^2$ is acceleration. Keep units in mind: a derivative with respect to time carries a 'per second' (or per hour)."
    ),
    "Exercises VI": (
        "The useful dodge is substitution (the chain rule). If $y$ is a function of $u$, and $u$ of $x$, then "
        "$dy/dx = (dy/du)\\,(du/dx)$. Let the inner lump be $u$, differentiate the outer power or root, "
        "and multiply by the inner derivative."
    ),
    "Exercises VII": (
        "String the coefficients: $dw/dx = (dw/dv)\\,(dv/du)\\,(du/dx)$. "
        "Find each factor separately, multiply, and only then substitute back so the answer is in the original letter."
    ),
    "Exercises VIII": (
        "Geometrically, $dy/dx$ is the slope of the tangent. At a given $x$, compute the derivative and (if asked) "
        "the angle $\\theta$ from $\\tan\\theta = dy/dx$. A horizontal tangent means $dy/dx=0$."
    ),
    "Exercises IX": (
        "For a maximum or minimum, solve $dy/dx=0$. Then use the second derivative (or the sign of the first) "
        "to tell max from min: $d^2y/dx^2<0$ is a max, $>0$ a min. In a word problem, write $y$ in terms of one variable first."
    ),
    "Exercises X": (
        "Curvature involves the second derivative. A point of inflection has $d^2y/dx^2=0$ (with a change of concavity). "
        "Plotting still helps: the second derivative tells you where the curve is bending up or down."
    ),
    "Exercises XI": (
        "Split a proper rational function into partial fractions, then differentiate (or later, integrate) each simple piece. "
        "If the numerator's degree is not lower, divide first. Repeated factors need terms like $A/(x-a)^2$."
    ),
    "Exercises XII": (
        "The exponential $\\epsilon^x$ is its own derivative. For $\\epsilon^{ax}$ the chain rule gives $a\\epsilon^{ax}$. "
        "The derivative of $\\log_\\epsilon x$ is $1/x$. Logarithmic differentiation helps with products, quotients, and variable exponents."
    ),
    "Exercises XIII": (
        "The die-away (or cooling, or decay) curve is $y=b\\epsilon^{-t/T}$. Its slope is $-(b/T)\\epsilon^{-t/T}$, always proportional "
        "to the remaining height. The time-constant $T$ is the time in which the quantity would fall to zero if it kept its first rate."
    ),
    "Exercises XIV": (
        "Differentiate sine and cosine as Thompson does from first principles, or use the standard forms: "
        "$d(\\sin x)/dx=\\cos x$ and $d(\\cos x)/dx=-\\sin x$. For $\\sin ax$ or $\\sin(ax+b)$, multiply by the inner derivative $a$."
    ),
    "Exercises XV": (
        "A partial derivative treats one letter as the growing variable and the others as constants. "
        "Write $\\partial y/\\partial x$ when $y$ depends on more than one independent variable. "
        "Do the ordinary rules, but differentiate only with respect to the chosen letter."
    ),
    "Exercises XVI": (
        "Integration is summing all the little bits. A geometric series, or a pile of strips, becomes an integral in the limit. "
        "The integral of $x^n$ is $x^{n+1}/(n+1)+C$ provided $n\\neq-1$. Always restore the constant of integration for an indefinite sum."
    ),
    "Exercises XVII": (
        "Integrating is the reverse of differentiating. If you know $dy/dx=f(x)$, then $y=\\int f(x)\\,dx+C$. "
        "Check by differentiating your answer. Use the table of standard forms, and do not forget $+C$."
    ),
    "Exercises XVIII": (
        "An area under $y=f(x)$ from $x=a$ to $x=b$ is the definite integral $\\int_a^b f(x)\\,dx$. "
        "Find the indefinite integral $F(x)$, then compute $F(b)-F(a)$. Watch for areas below the axis, which come out negative."
    ),
    "Exercises XIX": (
        "The usual dodges are: rearrange algebraically, substitute, integrate by parts, or split into partial fractions. "
        "The pitfall is forgetting the chain-rule factor, the constant $C$, or a term that looks negligible but is not."
    ),
}


def split_numbered(block: str) -> dict[int, str]:
    parts = re.split(r"(?:<p>)?\s*\((\d+)\)\s*", block)
    items: dict[int, str] = {}
    i = 1
    while i + 1 < len(parts):
        n = int(parts[i])
        text = parts[i + 1].strip()
        text = re.sub(r"</?p>", "\n", text)
        text = re.sub(r"<br\s*/?>", "\n", text)
        text = re.sub(r"\n{3,}", "\n\n", text).strip()
        # stop at a following heading remnant
        text = re.split(r"<h3", text)[0].strip()
        items[n] = text
        i += 2
    return items


def to_html(fragment: str) -> str:
    fragment = fragment.strip()
    if not fragment.startswith("<"):
        fragment = "<p>" + fragment + "</p>"
    return fragment


def extract_original() -> list[dict]:
    problems = []
    for src, cid in FILE_TO_CHAPTER.items():
        path = SRC / src
        if not path.exists():
            continue
        t = path.read_text(encoding="utf-8")
        for m in re.finditer(
            r"<hr><h3>(Exercises [IVX]+)</h3>([\s\S]*?)(?=<h3 class=\"answers\">|<p><h3 class=\"answers\">|<hr><h3>Exercises|Get Complete)",
            t,
        ):
            name = m.group(1)
            body = m.group(2)
            rest = t[m.end() :]
            am = re.search(
                r'class="answers">Answers</h3>([\s\S]*?)(?=<script type="text/javascript" src="https://payhip|<hr><h3>Exercises|Get Complete|<script src="j/jquery)',
                rest,
            )
            answers_block = am.group(1) if am else ""
            qs = split_numbered(body)
            ans = split_numbered(answers_block)
            meta = SET_META[name]
            chapter_id, section_id, section_title = meta
            base_expl = EXPLANATIONS[name]
            for n, q in qs.items():
                a = ans.get(n)
                if not a:
                    a = r"<p><em>See the original answers in the chapter reader (tap to reveal), or work the problem from first principles using this chapter's rule.</em></p>"
                else:
                    a = to_html(a)
                problems.append(
                    {
                        "id": f"{chapter_id}-{section_id}-{n}",
                        "chapterID": chapter_id,
                        "sectionID": section_id,
                        "sectionTitle": section_title,
                        "number": n,
                        "title": f"{name}, problem {n}",
                        "promptHTML": to_html(q),
                        "answerHTML": a,
                        "explanationHTML": f"<p>{base_expl}</p><p>Work this one with that rule, keeping every letter that is not the independent variable as a constant. Then differentiate your answer as a check.</p>",
                        "source": "original",
                    }
                )
    return problems


def extra(pid, chapter, section, section_title, number, title, prompt, answer, expl) -> dict:
    return {
        "id": pid,
        "chapterID": chapter,
        "sectionID": section,
        "sectionTitle": section_title,
        "number": number,
        "title": title,
        "promptHTML": f"<p>{prompt}</p>",
        "answerHTML": f"<p>{answer}</p>",
        "explanationHTML": expl if expl.startswith("<") else f"<p>{expl}</p>",
        "source": "extra",
    }


def extras() -> list[dict]:
    e = extra
    return [
        e("prologue-1", "prologue", "invitation", "The invitation", 1,
          "What the book promises",
          "In one sentence, what does Thompson claim about learning the easy parts of calculus?",
          "Anyone who will master the easy tricks thoroughly can learn them — “What one fool can do, another can.”",
          "The prologue is a pep talk, not a theorem. Thompson’s point is that textbooks often hide easy calculations behind impressive language. The work of the book is to show the easy parts plainly so the hard parts can come later."),
        e("prologue-2", "prologue", "invitation", "The invitation", 2,
          "Easy versus difficult tricks",
          "Does Thompson say that every calculus trick is easy?",
          "No. Some tricks are quite easy and some are enormously difficult. He only promises to present the parts that are not hard.",
          "This matters because it sets expectations: you should not feel cheated when a later problem is messy. First become fluent with $d$, $\\int$, and the power rule. Fluency there is what makes the rest possible."),
        e("prologue-3", "prologue", "invitation", "The invitation", 3,
          "How to read the book",
          "What should you do with a worked example in this book before looking at the next chapter?",
          "Re-work it yourself with the book closed, then invent one similar example and do that too.",
          "Thompson repeatedly tells the reader to make up examples. Calculus becomes easy by doing the same small motion many times, not by admiring someone else’s algebra."),

        e("ch01-d", "chapter-01", "symbol-d", "The symbol $d$", 1,
          "Read $dx$ in English",
          "State in ordinary English what $dx$ and $du$ mean.",
          "$dx$ means “a little bit of $x$.” $du$ means “a little bit of $u$.” Those little bits may be taken indefinitely small.",
          "The letter $d$ is not a number you cancel. It is an instruction: take an element of whatever follows. Polite books say “an element of”; Thompson says “a little bit of.” Same idea."),
        e("ch01-int", "chapter-01", "symbol-int", "The symbol $\\int$", 2,
          "Read an integral in English",
          "What does $\\int dx$ tell you to do? Why is the sign shaped like a long S?",
          "$\\int dx$ means “the sum of all the little bits of $x$,” which is the whole of $x$. The sign is a long S for “sum.”",
          "If one hour is $3600$ seconds, the whole hour is the sum of those little bits. That summing operation is integration. The word integral means the whole."),
        e("ch01-pair", "chapter-01", "symbol-int", "The symbol $\\int$", 3,
          "Two terrifying symbols",
          "How are $d$ and $\\int$ inverse ideas, in Thompson’s language?",
          "$d$ cuts a quantity into little bits; $\\int$ adds the little bits back into the whole.",
          "Keep this picture. Differentiation asks how a whole changes when you look at a little bit of growth. Integration asks what whole you get when you pile the little bits together."),
        e("ch01-check", "chapter-01", "symbol-d", "The symbol $d$", 4,
          "A tiny check",
          "If $x=10$ and you take a little bit $dx=0.01$, what is $x+dx$? Is $(dx)^2$ smaller still?",
          "$x+dx=10.01$. $(dx)^2=0.0001$, which is a little bit of a little bit — a second-order smallness.",
          "Chapter I only names the symbols; Chapter II explains why $(dx)^2$ may be thrown away. This numerical glimpse prepares that step."),

        e("ch02-orders", "chapter-02", "orders", "Degrees of smallness", 1,
          "Second order of smallness",
          "If $1/100$ is called small, what fraction is a small quantity of the second order? Of the third order?",
          "Second order: $1/10{,}000$. Third order: $1/1{,}000{,}000$.",
          "A second-order smallness is a small fraction of a small fraction. If $\\epsilon$ is small, $\\epsilon^2$ is far smaller, and becomes more negligible the smaller you take $\\epsilon$."),
        e("ch02-dx2", "chapter-02", "differentials", "Differentials", 2,
          "Which terms may we discard?",
          "If $dx$ is a little bit of $x$, may we neglect $x\\,dx$? May we neglect $(dx)^2$?",
          "Do not neglect $x\\,dx$ merely because $dx$ is small. Do neglect $(dx)^2$ as a second-order smallness once $dx$ itself is taken small enough.",
          "Thompson’s whole method hangs on this: first-order little bits must be kept, because they are the growth we care about. Second-order little bits of little bits vanish in comparison."),
        e("ch02-square", "chapter-02", "differentials", "Differentials", 3,
          "The growing square",
          "A square of side $x$ grows to side $x+dx$. Write the new area as three pieces and name the order of each.",
          "New area $= x^2 + 2x\\,dx + (dx)^2$. $x^2$ is the original area (finite). $2x\\,dx$ is first-order small. $(dx)^2$ is second-order small (the tiny corner).",
          "Look at Thompson’s square figures. The two rectangular strips are the real growth. The little square in the corner shrinks out of sight if $dx$ is small."),
        e("ch02-rel", "chapter-02", "orders", "Degrees of smallness", 4,
          "Relative minuteness",
          "Why is a farthing negligible compared with £1000 but not (as much) compared with a shilling?",
          "Smallness is relative. The same coin is a tiny fraction of a large sum and a noticeable fraction of a small one.",
          "Calculus never says a quantity is ‘small’ in the abstract. It is small compared with something else. That is why $(dx)^2/dx = dx$ can be made as small as we please."),

        e("ch03-ratio", "chapter-03", "growings", "Relative growings", 1,
          "The fundamental ratio",
          "If $y$ grows by $dy$ while $x$ grows by $dx$, what ratio does the calculus study, and what is it called?",
          "The ratio $dy/dx$, called the differential coefficient of $y$ with respect to $x$ (or the derived function of $y$).",
          "Both $dy$ and $dx$ may be indefinitely small, but their ratio can be an ordinary finite number (or an ordinary function of $x$). That finite ratio is the useful result."),
        e("ch03-function", "chapter-03", "function", "Functions", 2,
          "What is a function?",
          "If $y=x^2+4$, is $y$ a function of $x$? Is $x$ a function of $y$?",
          "Yes: $y$ depends on $x$, so $y$ is a function of $x$. Also $x=\\sqrt{y-4}$ (taking a sign), so $x$ is a function of $y$ as well.",
          "Thompson’s word function means “a thing that depends on another thing.” The independent variable is the one you choose to grow; the other follows."),
        e("ch03-time", "chapter-03", "independent", "Independent variable", 3,
          "Time as the grower",
          "A stone falls so that $s=16t^2$ (feet, seconds). What is the independent variable? What will $ds/dt$ mean?",
          "Time $t$ is independent. $ds/dt$ is the rate of growth of distance with time — the velocity.",
          "Nothing in the algebra forces $x$ to be the independent variable. If time is what you operate upon, you differentiate with respect to $t$."),
        e("ch03-notation", "chapter-03", "notation", "Notation", 4,
          "Several notations, one idea",
          "Name two ways of writing the differential coefficient of $y$ with respect to $x$.",
          "$\\dfrac{dy}{dx}$ and $f'(x)$ (if $y=f(x)$). Thompson also writes the operator as $\\dfrac{d}{dx}$.",
          "Do not let extra notation frighten you. Every form means “how fast $y$ grows when $x$ grows.”"),

        e("ch04-x2", "chapter-04", "case-x2", "Case $y=x^2$", 1,
          "Derive $y=x^2$ from first principles",
          "Starting from $y=x^2$, let $x$ become $x+dx$ and $y$ become $y+dy$. Discard second-order smallness and find $dy/dx$.",
          "$dy/dx=2x$.",
          "<p>Expand $(x+dx)^2=x^2+2x\\,dx+(dx)^2$. Drop $(dx)^2$. Subtract $y=x^2$ to leave $dy=2x\\,dx$. Divide by $dx$.</p><p>That is the model for every later first-principles proof in the book.</p>"),
        e("ch04-rule", "chapter-04", "power-rule", "The power rule", 2,
          "State the power rule",
          "State Thompson’s rule for differentiating $x^n$, and use it on $y=x^5$ and $y=\\sqrt{x}$.",
          "Multiply by the power and reduce the power by one: $nx^{n-1}$. For $x^5$, $5x^4$. For $\\sqrt{x}=x^{1/2}$, $\\tfrac12 x^{-1/2}=1/(2\\sqrt{x})$.",
          "The rule holds for negative and fractional $n$ as well; Chapters IV and V verify several cases from first principles and the binomial theorem."),
        e("ch04-num", "chapter-04", "case-x2", "Case $y=x^2$", 3,
          "A numerical growing",
          "If $y=x^2$ and $x=10$, what is $dy/dx$? If $x$ then increases by $0.01$, about how much does $y$ increase?",
          "$dy/dx=20$. So $dy\\approx 20\\times 0.01=0.2$. (True increase is $10.01^2-100=0.2001$.)",
          "The discarded $(dx)^2=0.0001$ is the extra $0.0001$ in the exact increase. First-order calculus captured almost all of the growth."),

        e("ch05-add", "chapter-05", "added", "Added constants", 1,
          "Why added constants vanish",
          "Differentiate $y=x^3+5$ and $y=x^3$ from first principles. Why is the $5$ invisible in $dy/dx$?",
          "Both give $dy/dx=3x^2$. The $+5$ is in $y$ and in $y+dy$, so it cancels when you subtract.",
          "An added constant raises the whole graph without changing its slope. Differentiation cares about growth, not about where you started."),
        e("ch05-mul", "chapter-05", "multiplied", "Multiplied constants", 2,
          "Why multiplied constants remain",
          "If $y=7x^2$, what is $dy/dx$? What general rule does this illustrate?",
          "$dy/dx=14x$. A constant factor comes out in front and multiplies the derived function.",
          "If everything is seven times taller, its growth is seven times the growth of the un-multiplied function. So constants that multiply stay."),
        e("ch05-mix", "chapter-05", "multiplied", "Multiplied constants", 3,
          "Mixed constants",
          "Differentiate $y=4x^3-3x+2$.",
          "$dy/dx=12x^2-3$.",
          "Handle each term: $4\\cdot 3x^2$ from the first, $-3$ from the second, $0$ from the added $2$."),

        e("ch06-sum", "chapter-06", "sums", "Sums and differences", 1,
          "Term by term",
          "Why may you differentiate $u+v-w$ by differentiating each piece?",
          "Because a little bit of a sum is the sum of the little bits: $d(u+v-w)=du+dv-dw$. Divide by $dx$.",
          "This is the friendliest rule in the book. Use it constantly to break a long expression into short ones."),
        e("ch06-prod", "chapter-06", "products", "Products", 2,
          "Product rule from first principles",
          "If $y=uv$, show why $dy=u\\,dv+v\\,du$ (after discarding second order), and write $dy/dx$.",
          "$y+dy=(u+du)(v+dv)=uv+u\\,dv+v\\,du+du\\,dv$. Drop $du\\,dv$. Subtract $uv$. So $dy/dx=u\\,dv/dx+v\\,du/dx$.",
          "The tiny rectangle $du\\,dv$ is second-order small, like $(dx)^2$. The two strips $u\\,dv$ and $v\\,du$ are the real growth of a product."),
        e("ch06-quot", "chapter-06", "quotients", "Quotients", 3,
          "Quotient rule",
          "State the rule for $y=u/v$, and apply it to $y=x^2/(x+1)$ (leave unsimplified if you wish).",
          "$\\dfrac{dy}{dx}=\\dfrac{v\\,du/dx-u\\,dv/dx}{v^2}$. Here $u=x^2$, $v=x+1$, so $\\dfrac{(x+1)2x-x^2\\cdot 1}{(x+1)^2}=\\dfrac{x^2+2x}{(x+1)^2}$.",
          "Remember the minus: the denominator’s growth is subtracted. Low-minus-high over square, some students chant; better to remember the first-principles division."),

        e("ch07-second", "chapter-07", "second", "Second derived functions", 1,
          "Meaning of the second derivative",
          "If $y$ is distance and $x$ is time, what are $dy/dx$ and $d^2y/dx^2$?",
          "Velocity and acceleration.",
          "Each differentiation answers “how fast is that growing?” Velocity is how fast distance grows; acceleration is how fast velocity grows."),
        e("ch07-poly", "chapter-07", "second", "Second derived functions", 2,
          "A cubic",
          "For $y=x^3-3x^2+2$, find $dy/dx$, $d^2y/dx^2$, and $d^3y/dx^3$.",
          "$3x^2-6x$; $6x-6$; $6$. Higher derivatives are $0$.",
          "Just keep differentiating. After three steps a cubic is exhausted, as Thompson’s $y=x^4$ example is exhausted at the fourth derivative."),
        e("ch07-notation", "chapter-07", "second", "Second derived functions", 3,
          "Dashes",
          "If $y=f(x)$, write the first three derived functions in dash notation.",
          "$f'(x)$, $f''(x)$, $f'''(x)$.",
          "Dashes are handy in text; Leibniz’s $d^2y/dx^2$ is clearer when you must remember with respect to what."),

        e("ch08-vel", "chapter-08", "velocity", "Velocity", 1,
          "Falling stone",
          "If $s=16t^2$, find the velocity and acceleration. What is the speed after $3$ seconds?",
          "$v=ds/dt=32t$ ft/s; $a=d^2s/dt^2=32$ ft/s$^2$. After $3$ s the speed is $96$ ft/s.",
          "Distance is given as a function of time, so differentiate with respect to $t$. Acceleration is constant, as for gravity in this old-fashioned $16t^2$ law (using $g\\approx 32$)."),
        e("ch08-max", "chapter-08", "velocity", "Velocity", 2,
          "When velocity is zero",
          "A height is $y=40t-16t^2$. When is the body instantaneously at rest? Is that a highest point?",
          "At rest when $dy/dt=40-32t=0$, so $t=1.25$ s. Then $d^2y/dt^2=-32<0$, so it is a maximum height.",
          "Chapter VIII prepares maxima of motion; Chapter XI treats maxima in general. Zero derivative means the graph is instantaneously level."),
        e("ch08-units", "chapter-08", "velocity", "Velocity", 3,
          "Read the units",
          "If $q$ is quantity of water in gallons and $t$ is hours, what are the units of $dq/dt$?",
          "Gallons per hour — the rate of filling (or emptying).",
          "The $d$ does not have units of its own. $dq/dt$ has units of $q$ divided by units of $t$."),

        e("ch09-dodge", "chapter-09", "dodge", "The substitution dodge", 1,
          "Name the inner function",
          "To differentiate $y=(x^2+1)^5$, what would you let $u$ be, and what is $dy/dx$?",
          "Let $u=x^2+1$. Then $y=u^5$, $dy/dx=5u^4\\cdot 2x=10x(x^2+1)^4$.",
          "This dodge is the chain rule. Never differentiate the outer power and forget to multiply by the inner derivative $du/dx$."),
        e("ch09-root", "chapter-09", "dodge", "The substitution dodge", 2,
          "A root",
          "Differentiate $y=\\sqrt{3x+2}$.",
          "$dy/dx=\\dfrac{3}{2\\sqrt{3x+2}}$.",
          "Write $y=(3x+2)^{1/2}$. Power rule gives $\\tfrac12 (3x+2)^{-1/2}$ times $3$."),
        e("ch09-chain", "chapter-09", "chain", "Chains of coefficients", 3,
          "Three links",
          "If $y=u^2$, $u=3v$, $v=x+1$, find $dy/dx$ by chaining.",
          "$dy/dx=(dy/du)(du/dv)(dv/dx)=2u\\cdot 3\\cdot 1=6u=18(x+1)$. (Also $y=9(x+1)^2$, derivative $18(x+1)$.)",
          "Multiply the links, then substitute back. Checking by writing $y$ in terms of $x$ is always fair."),

        e("ch10-slope", "chapter-10", "slope", "Slope of a curve", 1,
          "Tangent slope",
          "For $y=x^2$, what is the slope of the tangent at $x=3$? What is the equation of that tangent?",
          "Slope $2x=6$. Tangent: $Y-9=6(X-3)$, or $Y=6X-9$.",
          "The derivative at a point is the slope of the tangent there. Use the point-slope form of a line."),
        e("ch10-angle", "chapter-10", "slope", "Slope of a curve", 2,
          "Angle with the $x$-axis",
          "If $dy/dx=1$ at a point, what angle does the tangent make with the $x$-axis?",
          "$45^\\circ$, because $\\tan\\theta=1$.",
          "Slope is $\\tan\\theta$, not $\\theta$ itself. A slope of $0$ is horizontal; a very large slope is nearly vertical."),
        e("ch10-horiz", "chapter-10", "slope", "Slope of a curve", 3,
          "Horizontal tangent",
          "Find the point on $y=x^2-4x+1$ where the tangent is horizontal.",
          "$dy/dx=2x-4=0$ at $x=2$, $y=-3$. Point $(2,-3)$.",
          "Horizontal means slope $0$. That is the same condition used later for maxima and minima."),

        e("ch11-test", "chapter-11", "maxmin", "Maxima and minima", 1,
          "First and second tests",
          "How do you find a maximum or minimum of $y=f(x)$, and how do you tell which is which?",
          "Solve $f'(x)=0$. If $f''(x)<0$ it is a max; if $f''(x)>0$ a min. (If $f''=0$, test further.)",
          "Think of a hilltop: the slope passes from $+$ through $0$ to $-$. A valley does the opposite. The second derivative is the growth of the slope."),
        e("ch11-quad", "chapter-11", "maxmin", "Maxima and minima", 2,
          "A downward parabola",
          "Find the maximum of $y=6x-x^2$.",
          "$dy/dx=6-2x=0$ at $x=3$, $y=9$. $d^2y/dx^2=-2<0$, so a maximum.",
          "You could also complete the square: $y=9-(x-3)^2\\le 9$. Calculus handles cases where completing the square is hopeless."),
        e("ch11-word", "chapter-11", "maxmin", "Maxima and minima", 3,
          "A rectangle of given perimeter",
          "A rectangle has perimeter $20$. What dimensions maximize the area?",
          "A square $5\\times 5$, area $25$.",
          "<p>Let sides be $x$ and $10-x$. Area $A=x(10-x)=10x-x^2$. $dA/dx=10-2x=0$ at $x=5$.</p><p>Thompson’s Chapter XI is full of this pattern: one equation of constraint, one quantity to maximize.</p>"),

        e("ch12-inflect", "chapter-12", "curvature", "Curvature of curves", 1,
          "Inflection",
          "What does $d^2y/dx^2=0$ often mark on a curve?",
          "A point of inflection, where concavity changes (the curve stops bending one way and begins bending the other).",
          "The second derivative is the rate of change of slope. When that rate is zero and changes sign, the bend switches. Always check a sign change; $f''=0$ alone is not enough in every odd case."),
        e("ch12-bend", "chapter-12", "curvature", "Curvature of curves", 2,
          "Reading $f''$",
          "If $d^2y/dx^2>0$ along an interval, is the curve bending up or down?",
          "Bending up (concave up, like a cup). Slope is increasing.",
          "A cup holds water: second derivative positive. A hill sheds water: second derivative negative."),
        e("ch12-cubic", "chapter-12", "curvature", "Curvature of curves", 3,
          "A cubic’s inflection",
          "For $y=x^3$, where is the inflection? What is the slope there?",
          "At $x=0$, $y=0$. Slope $dy/dx=3x^2=0$ as well — a flat inflection.",
          "$y''=6x$ changes from negative to positive at $0$. The famous cubic wiggle is the picture to keep."),

        e("ch13-pf", "chapter-13", "partial-fractions", "Partial fractions", 1,
          "Split a simple one",
          "Decompose $\\dfrac{1}{(x-1)(x-2)}$ into partial fractions.",
          "$\\dfrac{1}{x-2}-\\dfrac{1}{x-1}$ (equivalently $\\dfrac{-1}{x-1}+\\dfrac{1}{x-2}$).",
          "Write $\\dfrac{A}{x-1}+\\dfrac{B}{x-2}$. Then $A(x-2)+B(x-1)=1$. Set $x=1$ to get $A=-1$; $x=2$ to get $B=1$."),
        e("ch13-why", "chapter-13", "partial-fractions", "Partial fractions", 2,
          "Why bother?",
          "Why does Thompson split fractions before differentiating or integrating?",
          "Each piece $A/(x-a)$ is easy: its derivative is $-A/(x-a)^2$, and (later) its integral is $A\\log(x-a)$.",
          "The dodge is not ornamental. It turns an ugly rational function into a handful of standard forms."),
        e("ch13-improper", "chapter-13", "partial-fractions", "Partial fractions", 3,
          "Improper fraction",
          "Before splitting $\\dfrac{x^2+1}{x-1}$, what must you do?",
          "Divide first, because the numerator’s degree is not less than the denominator’s: $x+1+\\dfrac{2}{x-1}$.",
          "Partial fractions apply to the proper leftover. Polynomial division is the opening move."),

        e("ch14-e", "chapter-14", "exponential", "The exponential", 1,
          "The remarkable property",
          "What is special about $y=\\epsilon^x$ when you differentiate it?",
          "It is unchanged: $dy/dx=\\epsilon^x$.",
          "That is why $\\epsilon$ (Thompson’s $\\epsilon$, now usually $e\\approx 2.71828$) is the natural base. Compound interest taken continuously produces this function."),
        e("ch14-ax", "chapter-14", "exponential", "The exponential", 2,
          "Chain rule with $\\epsilon$",
          "Differentiate $y=\\epsilon^{3x}$ and $y=\\epsilon^{-x/2}$.",
          "$3\\epsilon^{3x}$ and $-\\tfrac12 \\epsilon^{-x/2}$.",
          "Always multiply by the derivative of the exponent. This is the substitution dodge of Chapter IX applied to $\\epsilon^u$."),
        e("ch14-log", "chapter-14", "log", "Logarithms", 3,
          "Logarithmic derivative",
          "If $y=\\log_\\epsilon x$, what is $dy/dx$? What if $y=\\log_\\epsilon (3x^2+1)$?",
          "$1/x$; and $6x/(3x^2+1)$.",
          "The derivative of $\\log u$ is $(1/u)\\,du/dx$. That is why logarithmic differentiation turns products into sums."),

        e("ch14b-decay", "chapter-14b", "die-away", "The die-away curve", 1,
          "Cooling",
          "A temperature excess falls as $y=b\\epsilon^{-t/T}$. What is $dy/dt$, and why is it proportional to $y$ itself?",
          "$dy/dt=-(b/T)\\epsilon^{-t/T}= -y/T$. The rate of cooling is proportional to the remaining excess.",
          "That is Newton’s law of cooling in calculus dress. The same equation describes leaky capacitors, dying radioactivity (to a first look), and other die-away processes."),
        e("ch14b-half", "chapter-14b", "die-away", "The die-away curve", 2,
          "Time constant and half-life",
          "If a quantity halves in $24$ minutes, how is the time-constant $T$ related to that half-life?",
          "Set $\\epsilon^{-t/T}=1/2$ at $t=24$, so $T=24/\\log_\\epsilon 2 \\approx 24/0.693 \\approx 34.6$ minutes.",
          "Half-life is not the time-constant. The time-constant is the time to fall to $1/\\epsilon\\approx 37\\%$ of the start, if the law is exponential."),
        e("ch14b-rise", "chapter-14b", "die-away", "The die-away curve", 3,
          "The rise-to-a-limit curve",
          "What curve is $y=A(1-\\epsilon^{-t/T})$, and what is $y$ as $t\\to\\infty$?",
          "A quantity that rises toward a limit $A$ (charging, warming up). $y\\to A$.",
          "It is $A$ minus a die-away term. Early on the slope is steep ($A/T$); later it flattens toward the ceiling $A$."),

        e("ch15-sin", "chapter-15", "trig", "Sines and cosines", 1,
          "Standard pair",
          "Write $d(\\sin x)/dx$ and $d(\\cos x)/dx$.",
          "$\\cos x$ and $-\\sin x$.",
          "The minus on the cosine is the part people drop. Picture the graphs: sine is steepest where cosine is $1$; cosine is falling where sine is positive."),
        e("ch15-chain", "chapter-15", "trig", "Sines and cosines", 2,
          "Sine of a multiple",
          "Differentiate $y=\\sin 5x$ and $y=\\cos(2x+\\pi/6)$.",
          "$5\\cos 5x$; $-2\\sin(2x+\\pi/6)$.",
          "Inner derivative multiplies. For $y=\\sin u$, $dy/dx=\\cos u\\, du/dx$."),
        e("ch15-max", "chapter-15", "trig", "Sines and cosines", 3,
          "A trig maximum",
          "Find the maximum of $y=\\sin x\\cos x$ for real $x$.",
          "$y=\\tfrac12\\sin 2x$, maximum $1/2$ when $\\sin 2x=1$.",
          "Use a double-angle identity, or differentiate $y'=\\cos^2 x-\\sin^2 x=\\cos 2x=0$."),

        e("ch16-partial", "chapter-16", "partial", "Partial derivatives", 1,
          "Two independent letters",
          "If $u=x^2 y^3$, find $\\partial u/\\partial x$ and $\\partial u/\\partial y$.",
          "$\\partial u/\\partial x=2x y^3$; $\\partial u/\\partial y=3x^2 y^2$.",
          "When $x$ grows, $y$ is treated as a constant, and vice versa. That is all “partial” means."),
        e("ch16-why", "chapter-16", "partial", "Partial derivatives", 2,
          "Why partial signs?",
          "Why write $\\partial u/\\partial x$ instead of $du/dx$ when $u=u(x,y)$?",
          "Because $u$ can also change through $y$. The curly $\\partial$ advertises that another variable is being held still.",
          "If $y$ itself depends on $x$, you need the total derivative $du/dx=\\partial u/\\partial x + (\\partial u/\\partial y)(dy/dx)$. Thompson leads up to that idea with examples."),
        e("ch16-check", "chapter-16", "partial", "Partial derivatives", 3,
          "A mixed surface",
          "For $z=x^2+xy+y^2$, compute both first partials and both second mixed partials $\\partial^2 z/\\partial y\\partial x$ and $\\partial^2 z/\\partial x\\partial y$.",
          "$z_x=2x+y$, $z_y=x+2y$. Mixed seconds both equal $1$.",
          "For ordinary smooth functions the mixed seconds agree. That is a useful check of algebra."),

        e("ch17-sum", "chapter-17", "summing", "Summing the bits", 1,
          "Integral as a sum",
          "Explain $\\int y\\,dx$ as a picture of little bits.",
          "Each little strip has area $y\\,dx$ (height times a little bit of width). The integral sums the strips, giving the whole area (or whole quantity).",
          "Thompson’s Chapter XVII is the inverse of Chapter I: $d$ cut things up, $\\int$ adds them. The $dx$ is the width of one strip."),
        e("ch17-power", "chapter-17", "summing", "Summing the bits", 2,
          "Reverse the power rule",
          "What is $\\int x^n\\,dx$ if $n\\neq -1$? Check by differentiating.",
          "$\\dfrac{x^{n+1}}{n+1}+C$. Differentiating brings the $n+1$ down and cancels the denominator, restoring $x^n$.",
          "The $+C$ is mandatory for an indefinite integral: any constant added to a function does not change its derivative."),
        e("ch17-n1", "chapter-17", "summing", "Summing the bits", 3,
          "The exceptional power",
          "Why does the power rule for integrals fail when $n=-1$? What replaces it?",
          "The formula would divide by zero. $\\int x^{-1}\\,dx=\\int dx/x=\\log_\\epsilon x+C$.",
          "That exception is why logarithms reappear the moment you integrate $1/x$."),

        e("ch18-reverse", "chapter-18", "reverse", "Reverse of differentiating", 1,
          "Undo a derivative",
          "If $dy/dx=6x^2$, what is $y$?",
          "$y=2x^3+C$.",
          "Ask: what function has derivative $6x^2$? Reverse the power rule: raise the power, divide by the new power. Then add $C$."),
        e("ch18-check", "chapter-18", "reverse", "Reverse of differentiating", 2,
          "Always check",
          "You guess $\\int 2x(x^2+1)^4\\,dx = \\tfrac15 (x^2+1)^5+C$. Verify.",
          "Yes: derivative is $(x^2+1)^4\\cdot 2x$ by the chain rule, which matches the integrand.",
          "The chain-rule factor $2x$ is exactly why this integral is easy. If the $2x$ were missing, substitution would still work after a little repair, or you would expand."),
        e("ch18-c", "chapter-18", "reverse", "Reverse of differentiating", 3,
          "Finding $C$",
          "If $dy/dx=3x^2$ and $y=4$ when $x=1$, find $y$.",
          "$y=x^3+C$; $4=1+C$ so $C=3$; $y=x^3+3$.",
          "A definite starting condition pins down $C$. Without it the integral is a whole family of parallel curves."),

        e("ch19-area", "chapter-19", "areas", "Areas by integrating", 1,
          "Definite integral",
          "Write the area between $y=x^2$, the $x$-axis, $x=1$ and $x=2$ as an integral, and evaluate it.",
          "$\\int_1^2 x^2\\,dx=\\bigl[x^3/3\\bigr]_1^2=8/3-1/3=7/3$.",
          "Find the indefinite integral, then subtract the value at the lower limit from the value at the upper limit. That is $F(b)-F(a)$."),
        e("ch19-below", "chapter-19", "areas", "Areas by integrating", 2,
          "Below the axis",
          "What happens if $f(x)$ is negative on $[a,b]$?",
          "The integral $\\int_a^b f(x)\\,dx$ is negative. It measures signed area. For “area of land” take absolute values or split where the curve crosses.",
          "The summing-of-strips picture still holds: strips below the axis have negative height $y$, so they contribute negatively."),
        e("ch19-geom", "chapter-19", "areas", "Areas by integrating", 3,
          "A known area",
          "Use integration to find the area of the triangle under $y=2x$ from $x=0$ to $x=3$, and compare with $\\tfrac12\\times\\mathrm{base}\\times\\mathrm{height}$.",
          "$\\int_0^3 2x\\,dx=[x^2]_0^3=9$. Geometry: base $3$, height $6$, area $9$.",
          "When a result is a famous formula, check it. Integration must reproduce school geometry or something is wrong."),

        e("ch20-parts", "chapter-20", "dodges", "Integration dodges", 1,
          "Integration by parts",
          "State Thompson’s reverse-product idea (integration by parts) in Leibniz form.",
          "$\\int u\\,dv = uv - \\int v\\,du$ (plus $C$ if indefinite).",
          "It is the product rule $d(uv)=u\\,dv+v\\,du$ turned backwards. Choose $u$ to become simpler when differentiated."),
        e("ch20-trap", "chapter-20", "pitfalls", "Pitfalls", 2,
          "A classic pitfall",
          "What is wrong with writing $\\int (3x+1)^2\\,dx = \\tfrac13 (3x+1)^3+C$?",
          "The chain-rule factor $3$ was forgotten. Correct: $\\tfrac{1}{9}(3x+1)^3+C$, because $d(3x+1)=3\\,dx$.",
          "Always differentiate your integral. If you do not get the integrand back, a constant factor from the inner function is the usual culprit."),
        e("ch20-pf", "chapter-20", "dodges", "Integration dodges", 3,
          "Partial fractions for integrals",
          "Integrate $\\dfrac{1}{x^2-1}$.",
          "Split as $\\tfrac12\\bigl(\\dfrac{1}{x-1}-\\dfrac{1}{x+1}\\bigr)$, so $\\tfrac12\\log\\dfrac{x-1}{x+1}+C$.",
          "Chapter XIII’s dodge pays rent here. Integrating a rational function is often “split, then logarithms.”"),

        e("ch21-de", "chapter-21", "solutions", "Finding some solutions", 1,
          "What is a solution?",
          "If a differential equation says $dy/dx=3y$, what does a “solution” mean?",
          "A function $y(x)$ which, when differentiated, satisfies the equation identically. Here $y=A\\epsilon^{3x}$.",
          "You are not solving for a number $x$. You are finding a whole function. The arbitrary constant $A$ is expected until extra data fix it."),
        e("ch21-sep", "chapter-21", "solutions", "Finding some solutions", 2,
          "Separable growth",
          "Solve $dy/dx=ky$ with $y(0)=y_0$.",
          "$y=y_0\\epsilon^{kx}$.",
          "Write $dy/y=k\\,dx$, integrate $\\log y=kx+C$, exponentiate. This is the law of organic growth from Chapter XIV, now seen as a differential equation."),
        e("ch21-check", "chapter-21", "solutions", "Finding some solutions", 3,
          "Verify a solution",
          "Show that $y=A\\cos ax+B\\sin ax$ satisfies $d^2y/dx^2=-a^2 y$.",
          "$y'=-Aa\\sin ax+Ba\\cos ax$, $y''=-Aa^2\\cos ax-Ba^2\\sin ax=-a^2 y$.",
          "Simple harmonic motion lives here. Two arbitrary constants $A,B$ match a second-order equation."),

        e("epi-1", "epilogue", "closing", "Closing thoughts", 1,
          "What you now own",
          "Name three processes you can now attempt without terror.",
          "Differentiate ordinary functions; find a max or min; integrate a power and an area. (Many other dodges too.)",
          "The epilogue is Thompson taking a bow. The test is not reciting terms — it is looking at $dy/dx$ without panic and knowing the next algebraic move."),
        e("epi-2", "epilogue", "closing", "Closing thoughts", 2,
          "The proverb again",
          "Why does Thompson repeat “What one fool can do, another can”?",
          "To insist that calculus is a craft of small tricks, not a priesthood. If a patient fool can do it, so can you.",
          "The joke is kind. It also warns against authors who make easy things look hard."),

        e("table-1", "standard-forms", "using-table", "Using the table", 1,
          "Read a row",
          "Using the table: if $y=x^n$, what are $dy/dx$ and $\\int y\\,dx$?",
          "$nx^{n-1}$ and $x^{n+1}/(n+1)+C$ (for $n\\neq-1$).",
          "The table is a memory palace. Middle column is the function; left its derivative; right its integral. Learn to move both ways."),
        e("table-2", "standard-forms", "using-table", "Using the table", 2,
          "Trig row",
          "From the table, write $\\int \\sin ax\\,dx$ and $\\int \\cos ax\\,dx$.",
          "$-\\dfrac{1}{a}\\cos ax+C$ and $\\dfrac{1}{a}\\sin ax+C$.",
          "The inner $a$ divides when you integrate, just as it multiplies when you differentiate. Check by differentiating the answers."),
        e("table-3", "standard-forms", "using-table", "Using the table", 3,
          "Logarithm row",
          "What function has derivative $1/x$? What is $\\int \\log_\\epsilon x\\,dx$?",
          "$\\log_\\epsilon x$ (plus $C$). And $x(\\log_\\epsilon x-1)+C$.",
          "The second is a standard “integration by parts” prize. The table lets you look it up until it becomes furniture in your head."),
    ]


def main() -> None:
    original = extract_original()
    extra_probs = extras()
    # extras first within each chapter feel better if we sort by chapter order then source then number
    chapter_order = [
        "prologue",
        *[f"chapter-{i:02d}" for i in range(1, 22) if i != 14],
        "chapter-14",
        "chapter-14b",
        *[f"chapter-{i:02d}" for i in range(15, 22)],
        "epilogue",
        "standard-forms",
    ]
    # fix order list uniqueness
    chapter_order = [
        "prologue",
        "chapter-01",
        "chapter-02",
        "chapter-03",
        "chapter-04",
        "chapter-05",
        "chapter-06",
        "chapter-07",
        "chapter-08",
        "chapter-09",
        "chapter-10",
        "chapter-11",
        "chapter-12",
        "chapter-13",
        "chapter-14",
        "chapter-14b",
        "chapter-15",
        "chapter-16",
        "chapter-17",
        "chapter-18",
        "chapter-19",
        "chapter-20",
        "chapter-21",
        "epilogue",
        "standard-forms",
    ]
    all_probs = extra_probs + original
    rank = {c: i for i, c in enumerate(chapter_order)}
    all_probs.sort(key=lambda p: (rank.get(p["chapterID"], 99), 0 if p["source"] == "extra" else 1, p["sectionID"], p["number"]))
    OUT.write_text(json.dumps(all_probs, indent=2, ensure_ascii=False), encoding="utf-8")
    from collections import Counter
    c = Counter(p["chapterID"] for p in all_probs)
    print("total", len(all_probs), "original", sum(1 for p in all_probs if p["source"]=="original"), "extra", sum(1 for p in all_probs if p["source"]=="extra"))
    for k in chapter_order:
        print(f"  {k:20} {c[k]}")


if __name__ == "__main__":
    main()

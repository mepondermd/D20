# Calculus Made Easy for iOS

A SwiftUI iOS/iPadOS reader for Silvanus P. Thompson’s *Calculus Made Easy* (second edition, 1914), with a hyperlinked table of contents, a hyperlinked subject index, and practice problems (answers and explanations) for every section.

The uploaded source was a Google Books HTML scan made of page images, so this app uses the public-domain book text (Project Gutenberg EBook #33283) together with the hand-converted HTML/figures published at [calculusmadeeasy.org](https://calculusmadeeasy.org/).

## Open the app

1. On a Mac, open `CalculusMadeEasy/CalculusMadeEasy.xcodeproj` in Xcode 16 or later.
2. Choose an iPhone or iPad simulator (iOS 17+).
3. Set your Development Team under the CalculusMadeEasy target if you want to run on a device.
4. Press Run.

## What you get

- **Contents** — linked chapters and in-chapter sections. Each chapter also links to its practice set.
- **Reader** — the book, with typeset mathematics (bundled KaTeX), figures, and previous/next navigation. Cross-references inside the text are live links.
- **Practice** — 300 problems: Thompson’s original exercises plus extra drills for chapters that had none. Answers are hidden until you ask; each problem has an explanation.
- **Index** — an alphabetical, hyperlinked index into chapters and anchors.

## Project layout

```
CalculusMadeEasy/
  CalculusMadeEasy.xcodeproj
  CalculusMadeEasy/
    CalculusMadeEasyApp.swift
    ContentView.swift
    Models/                 Swift models, TOC, index, navigation
    Views/                  SwiftUI + WKWebView reader
    Resources/
      Chapters/             cleaned chapter HTML
      Figures/              original diagrams
      KaTeX/                offline math renderer
      practice.json         practice problems
tools/                      scripts that rebuild HTML / practice.json
```

## Attribution

- Silvanus P. Thompson, *Calculus Made Easy*, 2nd ed., 1914 — public domain in the United States.
- Project Gutenberg EBook #33283, prepared by Paula Appling, Don Bindner, Chris Curnow, Andrew D. Hwang, and the Distributed Proofreaders.
- HTML conversion used by this app is based on the Gutenberg PDF (see calculusmadeeasy.org). KaTeX is MIT-licensed.

Practice explanations in this app are original teaching notes, not the paid solution booklet sold on calculusmadeeasy.org.

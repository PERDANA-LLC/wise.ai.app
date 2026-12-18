# Wise AI for Mac

The native macOS app (SwiftUI) of Wise AI. The web app is at https://github.com/PERDANA-LLC/wise.ai.

Build and open (needs Xcode or the Command Line Tools, and git; the build script fetches the Wise AI lessons from the public repo PERDANA-LLC/wise.ai):

```bash
./build-app.sh
open "build/Wise AI.app"
```

---


A native macOS app (SwiftUI) for the Wise AI lessons. Built 2026-12-18 at Thomas's request.

What it does:
- Home: the four tracks, progress (lessons finished, current level), how every lesson works, "Up next".
- Level 0-6 ladder: each level with the lessons that cover it.
- Track pages (A Personal, B GED level, C Small Business, D Christian): who it is for, ground rules, ready lessons, the level-by-level plan (from ../Concept.md).
- Lessons: reads ../Lessons/*.md directly (section outline on the left, tables, lists, links between lessons work).
- Quiz tab per lesson: built from each lesson's "## Quiz" and "Answer key:" lines. Type an answer, show the answer, mark yourself. Best score and finished lessons are saved on the Mac.
- Lesson plan page: ../Lesson-Plan.md.

Adding a lesson: save a new `Lesson-06-....md` in ../Lessons using the same layout (a "Track: ... Level: X to Y. Time: ..." line near the top, a "## Quiz" section with numbered questions and an "Answer key: 1. ... 2. ..." line), then rebuild.

## Build and run (this Mac)

```bash
./build-app.sh
open "build/Wise AI.app"
```

`build-app.sh` compiles with Swift Package Manager and copies the lessons into the app. Only Apple Command Line Tools are installed (no Xcode). The newest SDK (macOS 27) needs Xcode for SwiftUI macros, so the script builds with the macOS 26.x SDK from Command Line Tools when Xcode is missing. While developing, `swift run` also works and reads the lessons straight from ../Lessons.

The app is ad-hoc signed only (fine on this Mac; to share it with others it needs a Developer ID signature and notarization).

Screenshots: screenshots/home.png, screenshots/ladder.png.

Source: Sources/WiseAI/ (App.swift navigation, Curriculum.swift tracks and ladder, Lessons.swift parser and progress, MarkdownView.swift, Views.swift, LessonView.swift lesson reader and quiz).

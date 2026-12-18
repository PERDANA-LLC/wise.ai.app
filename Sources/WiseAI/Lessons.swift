import SwiftUI

struct QuizItem: Identifiable {
    let id: Int
    let question: String
    let answer: String
}

struct LessonSection: Identifiable {
    let id: Int
    let title: String
    let body: String
}

struct Lesson: Identifiable, Hashable {
    let id: Int              // lesson number
    let fileName: String
    let title: String
    let intro: String
    let trackIDs: [String]   // empty = all tracks
    let levelLow: Int
    let levelHigh: Int
    let time: String?
    let sections: [LessonSection]
    let quiz: [QuizItem]

    static func == (l: Lesson, r: Lesson) -> Bool { l.id == r.id }
    func hash(into h: inout Hasher) { h.combine(id) }

    var forAllTracks: Bool { trackIDs.isEmpty }
    func belongs(to t: String) -> Bool { forAllTracks || trackIDs.contains(t) }
    var levelText: String { levelLow == levelHigh ? "Level \(levelLow)" : "Level \(levelLow)-\(levelHigh)" }
    func covers(level: Int) -> Bool { level >= levelLow && level <= levelHigh }
}

// MARK: - Parsing the lesson Markdown files

enum LessonParser {
    static func parse(fileName: String, text: String) -> Lesson? {
        let number = Int(fileName.split(separator: "-").dropFirst().first ?? "") ?? 0
        let lines = text.components(separatedBy: "\n")
        guard let titleLine = lines.first(where: { $0.hasPrefix("# ") }) else { return nil }
        var title = String(titleLine.dropFirst(2))
        if let r = title.range(of: #"^Wise AI Lesson \d+:\s*"#, options: .regularExpression) {
            title.removeSubrange(r)
        }

        // Split into the intro (before the first "## ") and sections.
        var intro: [String] = []
        var sections: [(String, [String])] = []
        var started = false
        for line in lines where line != titleLine {
            if line.hasPrefix("## ") {
                started = true
                sections.append((String(line.dropFirst(3)), []))
            } else if started {
                sections[sections.count - 1].1.append(line)
            } else {
                intro.append(line)
            }
        }
        let introText = intro.joined(separator: "\n")

        // Meta line: "Track: D, ... Level: 1 to 4. Time: 60 to 90 minutes."
        let meta = intro.first(where: { $0.contains("Level:") }) ?? ""
        var low = 0, high = 0
        if let m = meta.firstMatch(of: /Level: (\d)(?: to (\d))?/) {
            low = Int(m.1) ?? 0
            high = m.2.flatMap { Int($0) } ?? low
        }
        var trackIDs: [String] = []
        if let tr = meta.range(of: "Track") {
            let end = meta.range(of: "Level:")?.lowerBound ?? meta.endIndex
            let part = String(meta[tr.lowerBound..<end])
            for m in part.matches(of: /\b([A-D])\b/) {
                let id = String(m.1)
                if !trackIDs.contains(id) { trackIDs.append(id) }
            }
        }
        var time: String? = nil
        if let m = meta.firstMatch(of: /Time: ([^.]+)\./) { time = String(m.1) }

        // Quiz
        var quiz: [QuizItem] = []
        var readSections: [LessonSection] = []
        for (i, s) in sections.enumerated() {
            if s.0.lowercased().hasPrefix("quiz") {
                quiz = parseQuiz(s.1)
            } else {
                readSections.append(LessonSection(id: i, title: s.0, body: s.1.joined(separator: "\n")))
            }
        }

        return Lesson(id: number, fileName: fileName, title: title, intro: introText,
                      trackIDs: trackIDs, levelLow: low, levelHigh: high, time: time,
                      sections: readSections, quiz: quiz)
    }

    static func parseQuiz(_ lines: [String]) -> [QuizItem] {
        var questions: [String] = []
        var answerLine = ""
        for line in lines {
            let t = line.trimmingCharacters(in: .whitespaces)
            if t.hasPrefix("Answer key:") {
                answerLine = String(t.dropFirst("Answer key:".count))
            } else if let m = t.firstMatch(of: /^\d+\.\s+(.*)$/) {
                questions.append(String(m.1))
            }
        }
        // Split "1. ... 2. ... 3. ..." by looking for each number in order.
        var answers: [String] = []
        var rest = Substring(answerLine)
        for n in 1...max(questions.count, 1) {
            let next = " \(n + 1). "
            guard let start = rest.range(of: "\(n). ") else { break }
            rest = rest[start.upperBound...]
            if n < questions.count, let stop = rest.range(of: next) {
                answers.append(String(rest[..<stop.lowerBound]).trimmingCharacters(in: .whitespaces))
                rest = rest[stop.lowerBound...]
            } else {
                answers.append(String(rest).trimmingCharacters(in: .whitespaces))
                break
            }
        }
        return questions.enumerated().map { i, q in
            QuizItem(id: i, question: q, answer: i < answers.count ? answers[i] : "See the lesson.")
        }
    }
}

// MARK: - Store: lessons + saved progress

@MainActor
final class LessonStore: ObservableObject {
    @Published var lessons: [Lesson] = []
    @Published var lessonPlan: String = ""
    @Published var loadError: String?
    @Published var completed: Set<Int> = []
    @Published var bestScores: [Int: Int] = [:]
    @Published var source: String = ""

    private let defaults = UserDefaults.standard

    init() {
        completed = Set(defaults.array(forKey: "completed") as? [Int] ?? [])
        if let d = defaults.dictionary(forKey: "bestScores") as? [String: Int] {
            bestScores = Dictionary(uniqueKeysWithValues: d.compactMap { k, v in Int(k).map { ($0, v) } })
        }
        load()
    }

    /// Lessons come from the app bundle (copied in by build-app.sh). When run with
    /// `swift run`, fall back to the project folder next to the package.
    private func contentFolder() -> URL? {
        let fm = FileManager.default
        if let res = Bundle.main.resourceURL?.appendingPathComponent("Content"),
           fm.fileExists(atPath: res.appendingPathComponent("Lessons").path) { return res }
        var dir = URL(fileURLWithPath: #filePath)
        for _ in 0..<4 { dir.deleteLastPathComponent() }   // Sources/WiseAI/file -> wise.ai
        if fm.fileExists(atPath: dir.appendingPathComponent("Lessons").path) { return dir }
        return nil
    }

    func load() {
        guard let folder = contentFolder() else {
            loadError = "Could not find the Lessons folder."
            return
        }
        source = folder.path
        let lessonDir = folder.appendingPathComponent("Lessons")
        let files = (try? FileManager.default.contentsOfDirectory(atPath: lessonDir.path)) ?? []
        lessons = files.filter { $0.hasSuffix(".md") }.sorted().compactMap { name in
            guard let text = try? String(contentsOf: lessonDir.appendingPathComponent(name), encoding: .utf8) else { return nil }
            return LessonParser.parse(fileName: name, text: text)
        }
        lessonPlan = (try? String(contentsOf: folder.appendingPathComponent("Lesson-Plan.md"), encoding: .utf8)) ?? ""
    }

    func lesson(fileName: String) -> Lesson? { lessons.first { $0.fileName == fileName } }

    func markComplete(_ lesson: Lesson, score: Int) {
        completed.insert(lesson.id)
        bestScores[lesson.id] = max(bestScores[lesson.id] ?? 0, score)
        save()
    }

    func resetProgress() {
        completed = []; bestScores = [:]; save()
    }

    private func save() {
        defaults.set(Array(completed), forKey: "completed")
        defaults.set(Dictionary(uniqueKeysWithValues: bestScores.map { (String($0.key), $0.value) }), forKey: "bestScores")
    }

    /// The learner's level: the highest level reached by a finished lesson.
    var currentLevel: Int {
        lessons.filter { completed.contains($0.id) }.map(\.levelHigh).max() ?? 0
    }
}

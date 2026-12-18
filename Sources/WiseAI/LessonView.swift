import SwiftUI

struct LessonView: View {
    @EnvironmentObject var store: LessonStore
    let lesson: Lesson
    @Binding var page: Page?
    @State private var tab = 0
    @State private var sectionID: Int?

    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Lesson \(lesson.id)").font(.caption.bold()).foregroundStyle(.secondary)
                Text(lesson.title).font(.title.bold())
                HStack {
                    TrackChips(lesson: lesson)
                    Spacer()
                    Picker("", selection: $tab) {
                        Text("Read").tag(0)
                        Text("Quiz (\(lesson.quiz.count))").tag(1)
                    }
                    .pickerStyle(.segmented).frame(width: 200)
                }
            }
            .padding(.horizontal, 28).padding(.vertical, 16)
            Divider()

            if tab == 0 { reader } else { QuizView(lesson: lesson) }
        }
        .navigationTitle("Lesson \(lesson.id)")
        .toolbar {
            ToolbarItemGroup {
                Button { go(-1) } label: { Image(systemName: "chevron.left") }
                    .disabled(neighbor(-1) == nil).help("Previous lesson")
                Button { go(1) } label: { Image(systemName: "chevron.right") }
                    .disabled(neighbor(1) == nil).help("Next lesson")
            }
        }
    }

    var reader: some View {
        HStack(spacing: 0) {
            // Section outline
            List(lesson.sections, selection: $sectionID) { s in
                Text(s.title).font(.callout).lineLimit(2).tag(s.id)
            }
            .listStyle(.sidebar)
            .frame(width: 220)

            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        MarkdownView(text: lesson.intro)
                            .font(.callout).foregroundStyle(.secondary)
                        ForEach(lesson.sections) { s in
                            VStack(alignment: .leading, spacing: 10) {
                                Text(s.title).font(.title2.bold()).padding(.top, 10)
                                MarkdownView(text: s.body)
                            }
                            .id(s.id)
                        }
                        Divider()
                        HStack {
                            Text("Done reading? Check what you learned.").foregroundStyle(.secondary)
                            Button("Take the quiz") { tab = 1 }.buttonStyle(.borderedProminent)
                        }
                    }
                    .padding(28)
                    .frame(maxWidth: 820, alignment: .leading)
                }
                .onChange(of: sectionID) { _, id in
                    if let id { withAnimation { proxy.scrollTo(id, anchor: .top) } }
                }
            }
        }
    }

    func neighbor(_ d: Int) -> Lesson? {
        guard let i = store.lessons.firstIndex(of: lesson) else { return nil }
        let j = i + d
        return store.lessons.indices.contains(j) ? store.lessons[j] : nil
    }
    func go(_ d: Int) { if let n = neighbor(d) { page = .lesson(n.id) } }
}

// MARK: - Quiz

struct QuizView: View {
    @EnvironmentObject var store: LessonStore
    let lesson: Lesson
    @State private var typed: [Int: String] = [:]
    @State private var revealed: Set<Int> = []
    @State private var marks: [Int: Bool] = [:]

    var score: Int { marks.values.filter { $0 }.count }
    var allMarked: Bool { marks.count == lesson.quiz.count && !lesson.quiz.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Write your answer, then show the answer and mark yourself honestly.")
                    .foregroundStyle(.secondary)
                ForEach(lesson.quiz) { q in
                    Card {
                        HStack(alignment: .firstTextBaseline) {
                            Text("\(q.id + 1).").font(.headline).foregroundStyle(Color.accentColor)
                            Inline(q.question).font(.headline).fixedSize(horizontal: false, vertical: true)
                        }
                        TextField("Your answer", text: Binding(get: { typed[q.id] ?? "" }, set: { typed[q.id] = $0 }), axis: .vertical)
                            .textFieldStyle(.roundedBorder).lineLimit(1...4)
                        if revealed.contains(q.id) {
                            VStack(alignment: .leading, spacing: 8) {
                                Label { Inline(q.answer).fixedSize(horizontal: false, vertical: true) } icon: {
                                    Image(systemName: "lightbulb.fill").foregroundStyle(.yellow)
                                }
                                HStack {
                                    markButton(q.id, true, "I got it", "checkmark.circle.fill", .green)
                                    markButton(q.id, false, "Not yet", "arrow.counterclockwise.circle.fill", .orange)
                                }
                            }
                            .padding(10)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.08)))
                        } else {
                            Button("Show answer") { withAnimation { _ = revealed.insert(q.id) } }
                        }
                    }
                }

                if allMarked {
                    Card {
                        HStack {
                            Image(systemName: score == lesson.quiz.count ? "star.circle.fill" : "checkmark.seal.fill")
                                .font(.largeTitle).foregroundStyle(score == lesson.quiz.count ? .yellow : .green)
                            VStack(alignment: .leading) {
                                Text("You got \(score) of \(lesson.quiz.count).").font(.title2.bold())
                                Text(score == lesson.quiz.count ? "Well done. Lesson finished." :
                                        "Lesson finished. Read the parts you missed again, then try once more.")
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Try again") { typed = [:]; revealed = []; marks = [:] }
                        }
                    }
                }
                if lesson.quiz.isEmpty {
                    Text("This lesson has no quiz yet.").foregroundStyle(.secondary)
                }
            }
            .padding(28)
            .frame(maxWidth: 820, alignment: .leading)
        }
    }

    func markButton(_ id: Int, _ right: Bool, _ title: String, _ symbol: String, _ color: Color) -> some View {
        Button {
            marks[id] = right
            if allMarked { store.markComplete(lesson, score: score) }
        } label: { Label(title, systemImage: symbol) }
            .buttonStyle(.bordered)
            .tint(marks[id] == right ? color : .secondary)
    }
}

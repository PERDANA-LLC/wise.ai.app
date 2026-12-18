import SwiftUI

// MARK: - Shared pieces

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { content }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.primary.opacity(0.08)))
    }
}

struct Chip: View {
    let text: String
    var color: Color = .accentColor
    var body: some View {
        Text(text).font(.caption.bold())
            .padding(.horizontal, 8).padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
            .foregroundStyle(color)
    }
}

struct TrackChips: View {
    let lesson: Lesson
    var body: some View {
        HStack(spacing: 6) {
            if lesson.forAllTracks {
                Chip(text: "All tracks", color: .teal)
            } else {
                ForEach(lesson.trackIDs, id: \.self) { id in
                    if let t = track(id) { Chip(text: "\(t.id) · \(t.name)", color: t.color) }
                }
            }
            Chip(text: lesson.levelText, color: .indigo)
            if let time = lesson.time { Chip(text: time, color: .gray) }
        }
    }
}

struct LessonRow: View {
    @EnvironmentObject var store: LessonStore
    let lesson: Lesson
    @Binding var page: Page?
    var body: some View {
        Button { page = .lesson(lesson.id) } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: store.completed.contains(lesson.id) ? "checkmark.circle.fill" : "\(lesson.id).circle")
                    .font(.title2)
                    .foregroundStyle(store.completed.contains(lesson.id) ? .green : .accentColor)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Lesson \(lesson.id): \(lesson.title)").font(.headline).multilineTextAlignment(.leading)
                    TrackChips(lesson: lesson)
                }
                Spacer()
                if let s = store.bestScores[lesson.id], !lesson.quiz.isEmpty {
                    Text("Quiz \(s)/\(lesson.quiz.count)").font(.caption).foregroundStyle(.secondary)
                }
                Image(systemName: "chevron.right").foregroundStyle(.tertiary)
            }
            .padding(12)
            .contentShape(Rectangle())
            .background(RoundedRectangle(cornerRadius: 10).fill(Color(nsColor: .controlBackgroundColor)))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Home

struct HomeView: View {
    @EnvironmentObject var store: LessonStore
    @Binding var page: Page?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Wise AI").font(.system(size: 40, weight: .bold, design: .rounded))
                    Text("Learn to use AI safely and well. Judgment first, then real tasks for your own life.")
                        .font(.title3).foregroundStyle(.secondary)
                }

                Card {
                    Text("“And the LORD answered me, and said, Write the vision, and make it plain upon tables, that he may run that readeth it.”")
                        .font(.body.italic())
                    Text("Habakkuk 2:2 (KJV)").font(.caption).foregroundStyle(.secondary)
                }

                HStack(spacing: 16) {
                    stat("\(store.completed.count) of \(store.lessons.count)", "lessons finished", "checkmark.seal.fill", .green)
                    stat("Level \(store.currentLevel)", ladder[min(store.currentLevel, 6)].name, "stairs", .indigo)
                    stat("4", "tracks, one engine", "square.grid.2x2.fill", .orange)
                }

                Text("Choose your track").font(.title2.bold())
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 16), GridItem(.flexible(), spacing: 16)], spacing: 16) {
                    ForEach(tracks) { t in
                        Button { page = .track(t.id) } label: {
                            Card {
                                HStack {
                                    Image(systemName: t.symbol).font(.title).foregroundStyle(t.color)
                                    Text("Track \(t.id). \(t.name)").font(.headline)
                                    Spacer()
                                    Text(lessonCount(store.lessons.filter { $0.belongs(to: t.id) }.count))
                                        .font(.caption).foregroundStyle(.secondary)
                                }
                                Text(t.who).font(.callout).foregroundStyle(.secondary).lineLimit(3)
                                    .multilineTextAlignment(.leading)
                            }
                        }.buttonStyle(.plain)
                    }
                }

                Text("How every lesson works").font(.title2.bold())
                HStack(alignment: .top, spacing: 12) {
                    step("eye.fill", "See it", "A real example of AI doing the task.")
                    step("hand.tap.fill", "Try it", "Practice with Gemini, Google Docs and Drive.")
                    step("checkmark.circle.fill", "Check it", "A short quiz with answers.")
                    step("tray.and.arrow.down.fill", "Keep it", "Save your own result in a Doc.")
                }

                if let next = store.lessons.first(where: { !store.completed.contains($0.id) }) {
                    Text("Up next").font(.title2.bold())
                    LessonRow(lesson: next, page: $page)
                }
                if let err = store.loadError { Text(err).foregroundStyle(.red) }
            }
            .padding(28)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .navigationTitle("Home")
    }

    func stat(_ value: String, _ label: String, _ symbol: String, _ color: Color) -> some View {
        Card {
            Image(systemName: symbol).font(.title2).foregroundStyle(color)
            Text(value).font(.title.bold())
            Text(label).font(.callout).foregroundStyle(.secondary)
        }
    }

    func step(_ symbol: String, _ title: String, _ text: String) -> some View {
        Card {
            Image(systemName: symbol).font(.title2).foregroundStyle(Color.accentColor)
            Text(title).font(.headline)
            Text(text).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Level ladder

struct LadderView: View {
    @EnvironmentObject var store: LessonStore
    @Binding var page: Page?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("The Level 0-6 ladder").font(.largeTitle.bold())
                Text("The same ladder in every track. Finish lessons to climb. A certificate at each level (coming later).")
                    .foregroundStyle(.secondary)
                ForEach(ladder.reversed()) { lvl in
                    let lessons = store.lessons.filter { $0.covers(level: lvl.id) }
                    let reached = lvl.id <= store.currentLevel
                    Card {
                        HStack(alignment: .top, spacing: 14) {
                            ZStack {
                                Circle().fill(reached ? Color.indigo : Color.secondary.opacity(0.15)).frame(width: 44, height: 44)
                                Text("\(lvl.id)").font(.title2.bold()).foregroundStyle(reached ? .white : .primary)
                            }
                            VStack(alignment: .leading, spacing: 6) {
                                Text(lvl.name).font(.title3.bold())
                                Text(lvl.summary).foregroundStyle(.secondary)
                                if lessons.isEmpty {
                                    Text("No lessons yet").font(.caption).foregroundStyle(.tertiary)
                                } else {
                                    FlowButtons(lessons: lessons, page: $page)
                                }
                            }
                        }
                    }
                    .padding(.leading, CGFloat(lvl.id) * 10)
                }
            }
            .padding(28)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .navigationTitle("Level ladder")
    }
}

struct FlowButtons: View {
    @EnvironmentObject var store: LessonStore
    let lessons: [Lesson]
    @Binding var page: Page?
    var body: some View {
        HStack(spacing: 6) {
            ForEach(lessons) { l in
                Button { page = .lesson(l.id) } label: {
                    Label("Lesson \(l.id)", systemImage: store.completed.contains(l.id) ? "checkmark.circle.fill" : "book")
                }
                .buttonStyle(.bordered).controlSize(.small)
                .help(l.title)
            }
        }
    }
}

// MARK: - Track

struct TrackView: View {
    @EnvironmentObject var store: LessonStore
    let track: Track
    @Binding var page: Page?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(spacing: 14) {
                    Image(systemName: track.symbol).font(.system(size: 40)).foregroundStyle(track.color)
                    VStack(alignment: .leading) {
                        Text("Track \(track.id). \(track.name)").font(.largeTitle.bold())
                        Text(track.size).foregroundStyle(.secondary)
                    }
                }
                Card {
                    info("Who", track.who)
                    info("What they want", track.wants)
                    info("Reading level", track.readingLevel)
                    info("Device", track.device)
                }
                if !track.rules.isEmpty {
                    Card {
                        Text("Ground rules").font(.headline)
                        ForEach(track.rules, id: \.self) { r in
                            Label(r, systemImage: "checkmark.shield.fill").foregroundStyle(.primary)
                        }
                    }
                }

                Text("Lessons ready now").font(.title2.bold())
                let ready = store.lessons.filter { $0.belongs(to: track.id) }
                if ready.isEmpty {
                    Text("No finished lessons for this track yet. The plan is below.").foregroundStyle(.secondary)
                }
                ForEach(ready) { LessonRow(lesson: $0, page: $page) }

                Text("The plan, level by level").font(.title2.bold())
                ForEach(0..<track.units.count, id: \.self) { i in
                    HStack(alignment: .top, spacing: 12) {
                        Text("\(i)").font(.headline).frame(width: 30, height: 30)
                            .background(Circle().fill(track.color.opacity(0.2)))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(ladder[i].name).font(.subheadline.bold())
                            Text(track.units[i]).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
            }
            .padding(28)
            .frame(maxWidth: 900, alignment: .leading)
        }
        .navigationTitle("Track \(track.id)")
    }

    func info(_ k: String, _ v: String) -> some View {
        HStack(alignment: .top) {
            Text(k).font(.callout.bold()).frame(width: 120, alignment: .leading)
            Text(v).font(.callout).fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Plain document

struct DocumentView: View {
    let title: String
    let text: String
    var body: some View {
        ScrollView {
            MarkdownView(text: text).padding(28).frame(maxWidth: 860, alignment: .leading)
        }
        .navigationTitle(title)
    }
}

func lessonCount(_ n: Int) -> String { n == 1 ? "1 lesson" : "\(n) lessons" }

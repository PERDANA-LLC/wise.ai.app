import SwiftUI
import AppKit

@main
struct WiseAIApp: App {
    @StateObject private var store = LessonStore()

    init() {
        // Running from `swift run` (no .app bundle): show a normal Dock app.
        NSApplication.shared.setActivationPolicy(.regular)
    }

    var body: some Scene {
        WindowGroup("Wise AI") {
            ContentView()
                .environmentObject(store)
                .frame(minWidth: 980, minHeight: 640)
                .onAppear { NSApplication.shared.activate(ignoringOtherApps: true) }
        }
        .commands {
            CommandGroup(after: .newItem) {
                Button("Reload Lessons") { store.load() }.keyboardShortcut("r")
            }
        }
    }
}

enum Page: Hashable {
    case home, ladder, plan
    case track(String)
    case lesson(Int)
}

struct ContentView: View {
    @EnvironmentObject var store: LessonStore
    @State private var page: Page? = .home

    var body: some View {
        NavigationSplitView {
            List(selection: $page) {
                Label("Home", systemImage: "house.fill").tag(Page.home)
                Label("Level 0-6 ladder", systemImage: "stairs").tag(Page.ladder)
                Label("Lesson plan", systemImage: "list.bullet.rectangle").tag(Page.plan)

                Section("Tracks") {
                    ForEach(tracks) { t in
                        Label { Text("\(t.id). \(t.name)") } icon: {
                            Image(systemName: t.symbol).foregroundStyle(t.color)
                        }.tag(Page.track(t.id))
                    }
                }
                Section("Lessons") {
                    ForEach(store.lessons) { l in
                        HStack {
                            Text("\(l.id)").font(.caption.bold()).frame(width: 18, height: 18)
                                .background(Circle().fill(store.completed.contains(l.id) ? Color.green.opacity(0.25) : Color.secondary.opacity(0.15)))
                            Text(l.title).lineLimit(2)
                            Spacer()
                            if store.completed.contains(l.id) {
                                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                            }
                        }.tag(Page.lesson(l.id))
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 240, ideal: 280)
        } detail: {
            NavigationStack {
                Group {
                    switch page ?? .home {
                    case .home: HomeView(page: $page)
                    case .ladder: LadderView(page: $page)
                    case .plan: DocumentView(title: "Lesson plan", text: store.lessonPlan)
                    case .track(let id): if let t = track(id) { TrackView(track: t, page: $page) }
                    case .lesson(let n):
                        if let l = store.lessons.first(where: { $0.id == n }) {
                            LessonView(lesson: l, page: $page).id(l.id)
                        }
                    }
                }
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            // Links between lessons ("Lesson-02-....md", "../Lesson-Plan.md") open inside the app.
            let name = url.lastPathComponent
            if let l = store.lesson(fileName: name) { page = .lesson(l.id); return .handled }
            if name == "Lesson-Plan.md" { page = .plan; return .handled }
            if url.scheme == "http" || url.scheme == "https" { return .systemAction }
            return .discarded
        })
    }
}

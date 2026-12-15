import SwiftUI

@main
struct CPATTrainerApp: App {
    @StateObject private var store = StationStore()

    var body: some Scene {
        WindowGroup {
            StationTabs()
                .environmentObject(store)
                .tint(Color.engine)
        }
    }
}

@MainActor
final class StationStore: ObservableObject {
    private let file = JournalFile(url: URL.applicationSupportDirectory.appending(path: "Station/journal-v1.json"))
    @Published var today = Day()
    @Published var journal = Journal() {
        didSet { if !loading { persist() } }
    }
    @Published private(set) var loading = true
    @Published private(set) var saveFailed = false

    init() { load() }

    func load() {
        do {
            journal = try file.load()
            loading = false
        } catch {
            // Never replace an unreadable journal with a fresh one.
            loading = true
        }
    }

    func persist() {
        do {
            try file.save(journal)
            saveFailed = false
        } catch {
            saveFailed = true
        }
    }
}

struct StationTabs: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.scenePhase) private var phase

    var body: some View {
        Group {
            if store.loading {
                ContentUnavailableView {
                    Label("Can’t open the journal", systemImage: "book.closed")
                } description: {
                    Text("Your saved file is untouched. Try opening it again.")
                } actions: {
                    Button("Retry") { store.load() }
                }
            } else {
                TabView {
                    NavigationStack { StationView() }
                        .tabItem { Label("Station", systemImage: "house.fill") }
                    ForEach(Track.allCases) { track in
                        NavigationStack { WeekView(track: track) }
                            .tabItem { Label(track.title, systemImage: track.icon) }
                    }
                    NavigationStack { GoalsView() }
                        .tabItem { Label("Goals", systemImage: "flag.fill") }
                }
                .safeAreaInset(edge: .top, spacing: 0) {
                    if store.saveFailed {
                        HStack {
                            Text("Changes are in memory only. Retry before closing.")
                            Spacer()
                            Button("Retry") { store.persist() }
                        }
                        .font(.subheadline.bold())
                        .padding().background(.yellow).foregroundStyle(.black)
                    }
                }
            }
        }
        .onChange(of: phase) { _, phase in
            if phase == .active { store.today = Day() }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            store.today = Day()
        }
    }
}

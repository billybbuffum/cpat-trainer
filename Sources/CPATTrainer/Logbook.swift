import SwiftUI

struct EntryEditor: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.dismiss) private var dismiss
    @State private var entry: Entry
    @State private var minutes: String
    @State private var removing = false

    init(entry: Entry) {
        _entry = State(initialValue: entry)
        _minutes = State(initialValue: entry.minutes.map(String.init) ?? "")
    }

    private var editing: Bool { store.journal.entries.contains { $0.id == entry.id } }
    private var valid: Bool {
        !entry.choice.title.trimmed.isEmpty && entry.day <= store.today &&
        (minutes.isEmpty || (1...1440).contains(Int(minutes) ?? 0))
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField(entry.track == .workout ? "What did you do?" : "What did you eat?",
                              text: $entry.choice.title, axis: .vertical)
                        .lineLimit(1...4)
                    DatePicker("Date", selection: Binding(get: { entry.day.date }, set: { entry.day = Day($0) }),
                               in: ...store.today.date, displayedComponents: .date)
                    if entry.track == .workout {
                        HStack {
                            Text("Minutes")
                            TextField("Optional", text: $minutes).keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                        }
                    }
                } header: {
                    Text(entry.track == .workout ? "Your workout" : "Your meal")
                } footer: {
                    if entry.day < store.journal.programStart {
                        Text("This stays in your logbook and won’t count toward week one.")
                    } else if let original = store.journal.item(entry.track, on: entry.day).choice {
                        Text("On the plan · \(original.title). Your log counts even if you did something different.")
                    } else {
                        Text("This counts toward your weekly goal.")
                    }
                }
                Section("Notes") {
                    TextField(entry.track == .workout ? "Sets, reps, weights or how it felt" : "Portions, swaps or prep notes",
                              text: $entry.notes, axis: .vertical)
                        .lineLimit(3...8)
                }
                if editing {
                    Button("Delete log", role: .destructive) { removing = true }
                }
            }
            .sheetForm()
            .navigationTitle(editing ? "Edit log" : "Log \(entry.track.rawValue)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Save") { save() }.disabled(!valid) }
            }
            .confirmationDialog("Delete this log?", isPresented: $removing, titleVisibility: .visible) {
                Button("Delete log", role: .destructive) {
                    store.journal.delete(entry)
                    dismiss()
                }
            }
        }
    }

    private func save() {
        entry.choice.title = entry.choice.title.trimmed
        if entry.choice.title != entry.choice.idea?.title { entry.choice.ideaID = nil }
        entry.minutes = Int(minutes)
        entry.notes = entry.notes.trimmed
        if store.journal.record(entry, today: store.today) { dismiss() }
    }
}

struct EntryRow: View {
    let entry: Entry
    var body: some View {
        HStack(spacing: 14) {
            Sticker(image: entry.track.artwork, size: 48)
            VStack(alignment: .leading, spacing: 5) {
                Text(entry.day.date.formatted(date: .abbreviated, time: .omitted)
                     + (entry.minutes.map { " · \($0) min" } ?? "")).eyebrow(entry.track.color)
                Text(entry.choice.title).font(.headline)
                if !entry.notes.isEmpty {
                    Text(entry.notes).font(.subheadline).foregroundStyle(Color.quiet)
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "pencil").foregroundStyle(Color.quiet)
        }
        .panel()
    }
}

struct Logbook: View {
    @EnvironmentObject private var store: StationStore
    @State private var draft: Entry?
    @State private var track: Track?

    private var entries: [Entry] {
        store.journal.entries.reversed().filter { track == nil || $0.track == track }.sorted { $0.day > $1.day }
    }

    var body: some View {
        Page {
            Picker("Show logs", selection: $track) {
                Text("All").tag(nil as Track?)
                ForEach(Track.allCases) { option in Text(option.title).tag(Optional(option)) }
            }
            .pickerStyle(.segmented)
            if entries.isEmpty {
                ContentUnavailableView("No logs yet", systemImage: "pawprint.fill",
                                       description: Text("Add a meal or workout, even if it wasn’t on the plan."))
            }
            LazyVStack(spacing: 12) {
                ForEach(entries) { entry in
                    Button { draft = entry } label: { EntryRow(entry: entry) }.buttonStyle(.plain)
                }
            }
        }
        .navigationTitle("Logbook").navigationBarTitleDisplayMode(.inline)
        .toolbar {
            Menu {
                ForEach(Track.allCases) { option in
                    Button(option.name) { draft = Entry(track: option, day: store.today, choice: Choice(title: "")) }
                }
            } label: { Label("Add log", systemImage: "plus") }
        }
        .sheet(item: $draft) { EntryEditor(entry: $0) }
    }
}

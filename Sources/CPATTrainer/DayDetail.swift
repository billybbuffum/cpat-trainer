import SwiftUI

struct DayDetail: View {
    @EnvironmentObject private var store: StationStore
    @State private var draft: Entry?
    @State private var choosing = false
    @State private var moving = false
    let track: Track
    let day: Day

    var body: some View {
        let item = store.journal.item(track, on: day)
        let logs = store.journal.logs(track, on: day)
        Page {
            if !logs.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Logged", systemImage: "checkmark.circle.fill").eyebrow(.pine)
                    ForEach(logs) { entry in
                        Button { draft = entry } label: { EntryRow(entry: entry) }.buttonStyle(.plain)
                    }
                    Button { logOwn() } label: {
                        Label("Log another \(track.rawValue)", systemImage: "plus.circle.fill")
                            .font(.headline).foregroundStyle(Color.engine).frame(minHeight: 44)
                    }
                }
            }
            HStack(spacing: 14) {
                Sticker(image: track.artwork, size: 74)
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.skipped ? "Skipped" : logs.isEmpty ? track.name : "Original plan").eyebrow(track.color)
                    Text(item.choice?.title ?? track.openTitle).font(.title2.bold())
                    if let idea = item.choice?.idea {
                        Text("\(idea.minutes) min" + (track == .meal ? " · 2 servings" : ""))
                            .font(.subheadline.bold()).foregroundStyle(Color.quiet)
                    }
                }
            }
            if logs.isEmpty {
                if day <= store.today {
                    VStack(spacing: 4) {
                        if item.choice != nil, !item.skipped {
                            Button {
                                draft = item.draft(for: track, on: day)
                            } label: {
                                Label(item.inProgress ? "Log checked steps" : "Log as planned", systemImage: "checkmark.circle.fill")
                            }
                                .buttonStyle(PrimaryButton())
                            Button(track.customAction) { logOwn() }
                                .font(.headline).foregroundStyle(Color.engine).frame(minHeight: 44)
                        } else {
                            Button { logOwn() } label: {
                                Label("Log a \(track.rawValue)", systemImage: "plus.circle.fill")
                            }
                            .buttonStyle(PrimaryButton())
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
                planOptions(item)
            }
            if let idea = item.choice?.idea {
                let canCheck = logs.isEmpty && !item.skipped && day <= store.today
                IdeaDetails(idea: idea, checked: item.checked, canCheck: canCheck) { index in
                    var updated = item
                    if !updated.checked.insert(index).inserted { updated.checked.remove(index) }
                    store.journal.plan(updated, for: track, on: day)
                }
                if canCheck && !item.checked.isEmpty {
                    Button { draft = item.draft(for: track, on: day) } label: {
                        Label(item.inProgress ? "Log checked steps" : "Log as planned", systemImage: "checkmark.circle.fill")
                    }
                    .buttonStyle(PrimaryButton())
                }
            } else if item.choice == nil && logs.isEmpty {
                Text(track == .workout
                     ? "Take the day off or choose a session. You can always log a walk, a class or your own workout."
                     : "Choose a recipe, make your own plan or just record what you ate.")
                    .foregroundStyle(Color.quiet)
            }
        }
        .navigationTitle(day.fullDate).navigationBarTitleDisplayMode(.inline)
        .sheet(item: $draft) { EntryEditor(entry: $0) }
        .sheet(isPresented: $choosing) { PlanPicker(track: track, day: day) }
        .sheet(isPresented: $moving) { MovePlan(track: track, day: day) }
    }

    private func logOwn() {
        draft = Entry(track: track, day: day, choice: Choice(title: ""))
    }

    private func planOptions(_ item: PlanItem) -> some View {
        VStack(spacing: 0) {
            Button { choosing = true } label: {
                Label(item.choice == nil ? "Choose a plan" : "Swap \(track.rawValue)",
                      systemImage: "arrow.triangle.2.circlepath")
                    .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
            }
            if item.choice != nil {
                Divider()
                Button { moving = true } label: {
                    Label("Move to another day", systemImage: "calendar")
                        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                }
                Divider()
                Button {
                    var updated = item
                    updated.skipped.toggle()
                    store.journal.plan(updated, for: track, on: day)
                } label: {
                    Label(item.skipped ? "Restore plan" : "Skip this time",
                          systemImage: item.skipped ? "arrow.uturn.backward" : "forward.end")
                        .frame(maxWidth: .infinity, minHeight: 46, alignment: .leading)
                }
            }
        }
        .font(.headline).padding(.horizontal, 8).panel(padding: 8)
    }
}

private struct IdeaDetails: View {
    let idea: Idea
    let checked: Set<Int>
    let canCheck: Bool
    let toggle: (Int) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let ingredients = idea.ingredients {
                Text("For two servings").font(.title3.bold())
                Text(ingredients)
            } else {
                Text("CPAT focus").eyebrow()
                Text(idea.events.map(\.title).joined(separator: " · ")).font(.headline)
                Text("Start light. Adjust the rounds and rest as needed. Stop if you feel pain or dizziness. Save test loads for supervised practice.")
                    .font(.subheadline).foregroundStyle(Color.quiet)
            }
            Text(idea.ingredients == nil ? "Session" : "Prep steps").font(.title3.bold())
            if canCheck {
                Text("Checked steps are saved here. Log your \(idea.ingredients == nil ? "workout" : "meal") to count it toward your goal.")
                    .font(.footnote).foregroundStyle(Color.quiet)
            }
            ForEach(idea.steps.indices, id: \.self) { index in
                let done = checked.contains(index)
                Button { toggle(index) } label: {
                    HStack(alignment: .top, spacing: 12) {
                        Image(systemName: done ? "checkmark.circle.fill" : "\(index + 1).circle")
                            .font(.title2).foregroundStyle(done ? Color.pine : .quiet)
                        Text(idea.steps[index]).multilineTextAlignment(.leading)
                            .foregroundStyle(done ? Color.quiet : .ink)
                        Spacer(minLength: 0)
                    }
                    .frame(minHeight: 44, alignment: .leading).contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(!canCheck)
                .accessibilityValue(done ? "Done" : "To do")
            }
            if idea.ingredients != nil {
                Text("Chill perishable food promptly in shallow containers. Refrigerate at 40°F or colder and use cooked leftovers within 3–4 days. Reheat leftovers to 165°F.")
                    .font(.footnote).foregroundStyle(Color.quiet)
                Link("USDA food storage guide", destination: URL(string: "https://ask.fsis.usda.gov/article/How-do-I-handle-leftovers-safely")!)
                    .font(.footnote.bold()).foregroundStyle(Color.pine)
            }
        }
        .panel()
    }
}

private struct PlanPicker: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.dismiss) private var dismiss
    let track: Track
    let day: Day
    @State private var custom = ""

    var body: some View {
        NavigationStack {
            List {
                Section("My own plan") {
                    TextField(track == .workout ? "e.g. Swim laps" : "e.g. Leftover curry", text: $custom)
                    Button("Plan my \(track.rawValue)") { select(Choice(title: custom.trimmed)) }
                        .disabled(custom.trimmed.isEmpty)
                }
                Section("Suggestions for \(day.shortDate)") {
                    ForEach(track.ideas) { idea in
                        Button { select(idea.choice) } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(idea.title).font(.headline).foregroundStyle(Color.ink)
                                Text("\(idea.minutes) min · " + (idea.ingredients == nil
                                    ? idea.events.map(\.title).joined(separator: ", ") : "2 servings"))
                                    .font(.subheadline).foregroundStyle(Color.quiet)
                            }
                            .frame(minHeight: 48)
                        }
                    }
                }
            }
            .sheetForm()
            .navigationTitle("Choose a \(track.rawValue)").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }

    private func select(_ choice: Choice) {
        store.journal.plan(PlanItem(choice: choice), for: track, on: day)
        dismiss()
    }
}

private struct MovePlan: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.dismiss) private var dismiss
    let track: Track
    let day: Day
    @State private var date = Date()

    var body: some View {
        let destination = Day(date)
        let other = store.journal.item(track, on: destination)
        let logged = !store.journal.logs(track, on: destination).isEmpty
        NavigationStack {
            Form {
                DatePicker("New date", selection: $date, in: store.today.date..., displayedComponents: .date)
                    .datePickerStyle(.graphical)
                if destination == day {
                    Text("Choose another day.")
                } else if logged {
                    Text("There’s already a log here. Choose another day.")
                } else if let title = other.choice?.title {
                    Text("Swap days? “\(title)” will move to \(day.shortDate).")
                } else {
                    Text("Move this \(track.rawValue) to \(destination.shortDate).")
                }
            }
            .sheetForm()
            .onAppear { date = max(store.today, day.adding(1)).date }
            .navigationTitle("Move from \(day.shortDate)").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(other.choice == nil ? "Move" : "Swap") {
                        if store.journal.move(track, from: day, to: destination) { dismiss() }
                    }
                    .disabled(logged || destination == day)
                }
            }
        }
    }
}

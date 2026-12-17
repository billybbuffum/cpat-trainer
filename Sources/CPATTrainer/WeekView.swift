import SwiftUI

struct WeekView: View {
    @EnvironmentObject private var store: StationStore
    @State private var offset = 0
    @State private var editing = false
    let track: Track

    var body: some View {
        let start = store.journal.programStart
        let previewing = store.today < start
        let monday = max(store.today, start).monday.adding(offset * 7)
        let count = store.journal.completed(track, in: monday)
        let target = store.journal.target(track, in: monday)
        Page {
            PageHeader(caption: track == .workout ? "Training plan" : "Meal prep", title: track.title) {
                Button { editing = true } label: { RoundIcon(symbol: "slider.horizontal.3") }
                    .accessibilityLabel("Adjust weekly goals")
            }
            HStack(spacing: 16) {
                Sticker(image: track.artwork, size: 72)
                VStack(alignment: .leading, spacing: 6) {
                    if monday < start.monday {
                        Text("Before the program").font(.title3.bold())
                        Text("Any logs here stay in your logbook and don’t affect your goals.")
                            .font(.subheadline).foregroundStyle(Color.quiet)
                    } else if previewing {
                        let frequency = target == 1 ? "1 day a week" : "\(target) days a week"
                        Text(monday == start.monday ? "Week one preview" : "Plan preview").font(.title3.bold())
                        Text("Starts \(start.shortDate) · " + (target == 0 ? "Suggestions paused" : frequency))
                            .font(.subheadline).foregroundStyle(Color.quiet)
                    } else {
                        Text(target == 0 ? "Suggestions paused" : count >= target ? "Weekly goal met!" : "Weekly goal")
                            .font(.title3.bold())
                        WeekMeter(track: track, count: count, target: target)
                        Text(track == .workout ? "Every workout counts." : "Any meal counts, including your own.")
                            .font(.subheadline).foregroundStyle(Color.quiet)
                    }
                }
            }
            .panel()
            HStack {
                Button { offset -= 1 } label: { RoundIcon(symbol: "chevron.left") }
                    .accessibilityLabel("Previous week")
                Spacer()
                Button { offset = 0 } label: {
                    VStack(spacing: 2) {
                        Text("\(monday.shortDate) – \(monday.adding(6).shortDate)").font(.headline.bold())
                        Text(previewing ? (offset == 0 ? "First week" : "Back to first week")
                             : (offset == 0 ? "This week" : "Back to this week"))
                            .font(.caption.bold()).foregroundStyle(Color.engine)
                    }
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                Spacer()
                Button { offset += 1 } label: { RoundIcon(symbol: "chevron.right") }
                    .accessibilityLabel("Next week")
            }
            VStack(spacing: 0) {
                ForEach(monday.week) { day in
                    NavigationLink { DayDetail(track: track, day: day) } label: {
                        WeekRow(track: track, day: day)
                    }
                    .buttonStyle(.plain)
                    if day != monday.adding(6) { Divider() }
                }
            }
            .panel(padding: 4)
            Text(track == .workout
                 ? "Pick any day to swap a session, move it or log what you did. Mix harder days with rest or easy movement."
                 : "Each recipe makes two portions. Tap any day for ingredients, prep steps or a different idea.")
                .font(.footnote).foregroundStyle(Color.quiet)
            if track == .workout {
                NavigationLink { FieldGuide() } label: {
                    Label("Explore all eight CPAT events", systemImage: "book.fill")
                        .font(.headline).foregroundStyle(Color.engine).frame(minHeight: 44)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: store.journal.programStart) { _, _ in offset = 0 }
        .onChange(of: store.today) { _, _ in offset = 0 }
        .sheet(isPresented: $editing) { TargetEditor() }
    }
}

private struct WeekRow: View {
    @EnvironmentObject private var store: StationStore
    let track: Track
    let day: Day

    var body: some View {
        let item = store.journal.item(track, on: day)
        let logs = store.journal.logs(track, on: day)
        HStack(spacing: 14) {
            VStack(spacing: 0) {
                Text(day.weekday).font(.caption.bold())
                Text(day.number).font(.headline)
            }
            .frame(width: 46, height: 50)
            .foregroundStyle(day == store.today ? Color.white : .ink)
            .background(day == store.today ? Color.redPaint : .paper, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(logs.last?.choice.title ?? item.choice?.title ?? track.openTitle)
                    .font(.headline)
                Group {
                    if !logs.isEmpty {
                        Label("\(logs.count) logged", systemImage: "checkmark.circle.fill").foregroundStyle(Color.pine)
                    } else if item.skipped {
                        Text("Skipped · Tap to restore")
                    } else if !item.checked.isEmpty {
                        Text(item.inProgress ? "In progress" : "Ready to log")
                    } else if day < store.journal.programStart {
                        Text("Before the program")
                    } else if item.choice == nil {
                        Text(day > store.today ? "Add a plan" : "Plan or log your own")
                    } else if day < store.today {
                        Text("Unlogged · Move or log")
                    } else if let idea = item.choice?.idea {
                        Text("\(idea.minutes) min" + (track == .meal ? " · 2 servings" : ""))
                    } else {
                        Text("Your plan")
                    }
                }
                .font(.subheadline).foregroundStyle(Color.quiet)
            }
            Spacer(minLength: 0)
            Forward()
        }
        .padding(11).contentShape(Rectangle())
        .accessibilityElement(children: .combine)
    }
}

struct TargetEditor: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.dismiss) private var dismiss
    @State private var workouts = 3
    @State private var meals = 5
    @State private var start = Date()

    var body: some View {
        NavigationStack {
            Form {
                if store.today <= store.journal.programStart {
                    Section {
                        DatePicker("Program start", selection: $start, in: store.today.date..., displayedComponents: .date)
                    } footer: {
                        Text("Workouts and meal plans start together. Earlier logs stay in your logbook and don’t count toward week one.")
                    }
                }
                Section {
                    Stepper("Workout days · \(workouts)", value: $workouts, in: 0...7)
                    Stepper("Meal days · \(meals)", value: $meals, in: 0...7)
                } header: {
                    Text("Days per week")
                } footer: {
                    Text("Each day with a log counts once, even if you change the plan. Set a goal to zero to pause new suggestions. Your edits, past plans and logs stay put.")
                }
                Section("About the station") {
                    Text("Station 8 is named for the eight CPAT events. Your plans and notes are saved locally on this device.")
                    let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
                    let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
                    Text("CPAT Trainer \(version) · Build \(build)").foregroundStyle(.secondary)
                }
            }
            .sheetForm()
            .navigationTitle("Weekly goals")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                start = store.journal.programStart.date
                workouts = store.journal.target(.workout, in: store.today)
                meals = store.journal.target(.meal, in: store.today)
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var journal = store.journal
                        journal.setProgramStart(Day(start), today: store.today)
                        journal.setTarget(workouts, for: .workout, today: store.today)
                        journal.setTarget(meals, for: .meal, today: store.today)
                        store.journal = journal
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

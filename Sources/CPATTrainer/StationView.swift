import SwiftUI

struct StationView: View {
    @EnvironmentObject private var store: StationStore
    @State private var pickedDay: Day?
    @State private var editGoals = false
    @State private var draft: Entry?

    private var previewing: Bool { store.today < store.journal.programStart }
    private var selected: Day { pickedDay ?? max(store.today, store.journal.programStart) }

    var body: some View {
        Page {
            PageHeader(caption: previewing ? "Week one preview" : store.today.fullDate, title: "Station 8") {
                NavigationLink { Logbook() } label: { RoundIcon(symbol: "clock.arrow.circlepath") }
                    .accessibilityLabel("Logbook")
                Button { editGoals = true } label: { RoundIcon(symbol: "slider.horizontal.3") }
                    .accessibilityLabel("Adjust weekly goals")
            }
            StationScene()
            HStack(spacing: 0) {
                ForEach(selected.week) { day in
                    dayButton(day)
                }
            }
            VStack(spacing: 10) {
                HStack {
                    Text(previewing ? selected.shortDate : selected == store.today ? "Today’s lineup" : selected.fullDate)
                        .font(.title2.bold()).accessibilityAddTraits(.isHeader)
                    Spacer()
                    if previewing || selected <= store.today {
                        Menu {
                            ForEach(Track.allCases) { track in
                                Button {
                                    draft = Entry(track: track, day: previewing ? store.today : selected, choice: Choice(title: ""))
                                } label: { Label(track.name, systemImage: track.icon) }
                            }
                        } label: {
                            Label(previewing ? "Log today" : "Log", systemImage: "plus.circle.fill")
                                .font(.headline).foregroundStyle(Color.engine)
                                .frame(minHeight: 44)
                        }
                    }
                }
                ForEach(Track.allCases) { track in
                    NavigationLink { DayDetail(track: track, day: selected) } label: {
                        LineupCard(track: track, day: selected)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: store.today) { _, _ in pickedDay = nil }
        .onChange(of: store.journal.programStart) { _, _ in pickedDay = nil }
        .sheet(isPresented: $editGoals) { TargetEditor() }
        .sheet(item: $draft) { EntryEditor(entry: $0) }
    }

    private func dayButton(_ day: Day) -> some View {
        let active = day == selected
        let complete = Track.allCases.contains { !store.journal.logs($0, on: day).isEmpty }
        return Button {
            pickedDay = day
        } label: {
            VStack(spacing: 3) {
                Text(day.weekday).font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.6)
                Text(day.number).font(.headline.bold())
                if complete {
                    Image(systemName: "pawprint.fill").font(.caption2)
                } else {
                    Circle().fill(day == store.today ? (active ? Color.white : .engine) : .clear)
                        .frame(width: 5, height: 5).frame(height: 12)
                }
            }
            .foregroundStyle(active ? Color.white : (day == store.today ? .engine : .ink))
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(active ? Color.redPaint : .clear, in: RoundedRectangle(cornerRadius: 17))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(day.fullDate + (day == store.today ? ", today" : "") + (complete ? ", activity logged" : ""))
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

private struct StationScene: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pats = 0

    private var greeting: String {
        let workouts = store.journal.completed(.workout, in: store.today)
        let meals = store.journal.completed(.meal, in: store.today)
        let workoutGoal = store.journal.target(.workout, in: store.today)
        let mealGoal = store.journal.target(.meal, in: store.today)
        let base: String
        if store.today < store.journal.programStart {
            base = "Enjoy your break! We start \(store.journal.programStart.shortDate)."
        } else if workoutGoal + mealGoal > 0 && workouts >= workoutGoal && meals >= mealGoal {
            base = "Weekly goals met! High five, partner!"
        } else if workouts + meals > 0 {
            base = "Spot saved you a seat on the engine!"
        } else {
            base = "Spot’s on duty. Let’s get started!"
        }
        let lines = [base, "One ear scratch for the crew chief!", "Tail wags count as cardio, right?", "Spot gives you four paws up!"]
        return lines[pats % lines.count]
    }

    var body: some View {
        Button { pats += 1 } label: {
            VStack(spacing: 0) {
                Artwork.station.resizable().scaledToFit()
                    .frame(maxWidth: .infinity)
                    .overlay(alignment: .topTrailing) {
                        if pats % 4 != 0 {
                            Image(systemName: "heart.fill").font(.title)
                                .foregroundStyle(Color.redPaint).shadow(color: .white, radius: 3)
                                .padding(16).symbolEffect(.bounce, value: reduceMotion ? 0 : pats)
                        }
                    }
                HStack(spacing: 8) {
                    Image(systemName: "pawprint.fill").rotationEffect(.degrees(-14)).foregroundStyle(Color.engine)
                    Text(greeting).font(.subheadline.bold()).multilineTextAlignment(.leading)
                }
                .frame(maxWidth: .infinity).padding(11).background(Color.biscuit)
            }
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Spot the Dalmatian at the firehouse. \(greeting)")
        .accessibilityHint("Pet Spot")
        .sensoryFeedback(.selection, trigger: pats)
    }
}

private struct LineupCard: View {
    @EnvironmentObject private var store: StationStore
    let track: Track
    let day: Day

    var body: some View {
        let item = store.journal.item(track, on: day)
        let logs = store.journal.logs(track, on: day)
        let title = logs.last?.choice.title ?? item.choice?.title ?? track.openTitle
        let duration = item.choice?.idea.map { " · \($0.minutes) min" } ?? ""
        let status = !logs.isEmpty ? " · Logged" : (item.skipped ? " · Skipped" : duration)
        HStack(spacing: 14) {
            Sticker(image: track.artwork, size: 62)
            VStack(alignment: .leading, spacing: 5) {
                Text(track.name + status).eyebrow(track.color)
                Text(title).font(.headline.bold()).fixedSize(horizontal: false, vertical: true)
                if min(store.today, day) >= store.journal.programStart {
                    WeekMeter(track: track, count: store.journal.completed(track, in: day),
                              target: store.journal.target(track, in: day))
                }
            }
            Spacer(minLength: 0)
            if logs.isEmpty { Forward() }
            else { Image(systemName: "checkmark.circle.fill").font(.title2).foregroundStyle(Color.pine) }
        }
        .panel(padding: 15)
        .accessibilityElement(children: .combine)
    }
}

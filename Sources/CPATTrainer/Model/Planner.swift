import Foundation

// A civil day stays on the same page of the journal across DST and time-zone changes.
struct Day: Codable, Hashable, Comparable, Identifiable {
    private let ordinal: Int
    var id: Int { ordinal }

    private static var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current
        return calendar
    }

    // Monday, January 5, 1970.
    private static var epoch: Date {
        calendar.date(from: DateComponents(year: 1970, month: 1, day: 5))!
    }

    init(_ date: Date = Date()) {
        ordinal = Self.calendar.dateComponents([.day], from: Self.epoch, to: Self.calendar.startOfDay(for: date)).day!
    }

    private init(ordinal: Int) { self.ordinal = ordinal }

    static let programLaunch = Day(calendar.date(from: DateComponents(year: 2026, month: 12, day: 21))!)

    var date: Date { Self.calendar.date(byAdding: .day, value: ordinal, to: Self.epoch)! }
    var monday: Day { adding(-((ordinal % 7 + 7) % 7)) }
    var week: [Day] { (0..<7).map(monday.adding) }
    func adding(_ days: Int) -> Day { Day(ordinal: ordinal + days) }
    static func < (lhs: Day, rhs: Day) -> Bool { lhs.ordinal < rhs.ordinal }
}

enum Track: String, Codable, CaseIterable, Identifiable {
    case workout, meal
    var id: Self { self }
    var name: String { self == .workout ? "Workout" : "Meal" }
    var title: String { self == .workout ? "Workouts" : "Meals" }
    var defaults: Int { self == .workout ? 3 : 5 }
    var ideas: [Idea] { self == .workout ? Idea.workouts : Idea.meals }
}

struct Choice: Codable, Equatable {
    var title: String
    var ideaID: String?
    var idea: Idea? { (Idea.workouts + Idea.meals).first { $0.id == ideaID } }
}

struct PlanItem: Codable, Equatable {
    var choice: Choice?
    var skipped = false
    var edited = false
    var checked: Set<Int> = []

    var inProgress: Bool {
        !checked.isEmpty && checked.count < (choice?.idea?.steps.count ?? 0)
    }

    func draft(for track: Track, on day: Day) -> Entry? {
        guard let choice else { return nil }
        var entry = Entry(track: track, day: day, choice: choice)
        if inProgress, let steps = choice.idea?.steps {
            let completed = steps.indices.filter(checked.contains).map { steps[$0] }
            entry.notes = completed.joined(separator: "\n")
        } else if track == .workout {
            entry.minutes = choice.idea?.minutes
        }
        return entry
    }
}

struct Entry: Codable, Identifiable, Equatable {
    var id = UUID()
    var track: Track
    var day: Day
    var choice: Choice
    var minutes: Int?
    var notes = ""
}

private struct Frequency: Codable {
    var track: Track
    var monday: Day
    var days: Int
}

private struct Schedule: Codable {
    var track: Track
    var monday: Day
    var items: [Day: PlanItem] = [:]
}

struct Journal: Codable {
    let joined: Day
    // Journals from before the start picker used the install day as day one.
    private var selectedStart: Day?
    var programStart: Day { selectedStart ?? joined }
    private var frequencies: [Frequency] = []
    private var schedules: [Schedule] = []
    private(set) var entries: [Entry] = []
    private(set) var results: [ResultEntry] = []
    var pushUpGoal = 10
    var gripGoal = 30

    init(joined: Day = Day()) {
        self.joined = joined
        prepareProgram()
    }

    mutating func prepareProgram() {
        guard selectedStart == nil else { return }
        setProgramStart(max(joined, .programLaunch), today: joined)
    }

    mutating func setProgramStart(_ day: Day, today: Day = Day()) {
        let previous = programStart
        guard previous >= today, day >= today else { return }
        selectedStart = day
        guard previous != day else { return }
        // Rebuild saved suggestions with the new week one, keeping intentional changes.
        for var week in schedules where week.monday >= min(previous, day).monday {
            fill(&week, from: week.monday)
            save(week)
        }
    }

    func target(_ track: Track, in day: Day) -> Int {
        frequencies.last { $0.track == track && $0.monday <= day.monday }?.days ?? track.defaults
    }

    func logs(_ track: Track, on day: Day) -> [Entry] {
        entries.filter { $0.track == track && $0.day == day }
    }

    func completed(_ track: Track, in day: Day) -> Int {
        daysLogged(track, monday: day.monday).filter { $0 >= programStart }.count
    }

    private func daysLogged(_ track: Track, monday: Day) -> Set<Day> {
        Set(entries.lazy.filter { $0.track == track && $0.day.monday == monday }.map(\.day))
    }

    func item(_ track: Track, on day: Day) -> PlanItem {
        schedule(track, day).items[day] ?? PlanItem()
    }

    private func schedule(_ track: Track, _ day: Day) -> Schedule {
        if let saved = schedules.first(where: { $0.track == track && $0.monday == day.monday }) {
            return saved
        }
        var schedule = Schedule(track: track, monday: day.monday)
        fill(&schedule, from: day.monday)
        return schedule
    }

    // Distribute suggestions across open days. Keep deliberate edits and past plans
    // in place when the weekly frequency changes.
    private func fill(_ schedule: inout Schedule, from earliestChange: Day) {
        let track = schedule.track
        let monday = schedule.monday
        let first = max(earliestChange, programStart)
        let logged = daysLogged(track, monday: monday)
        let done = logged.filter { $0 >= programStart }
        schedule.items = schedule.items.filter { day, item in
            day < earliestChange || item.edited || !item.checked.isEmpty || logged.contains(day)
        }
        let kept = schedule.items.filter { day, item in
            day >= first && item.choice != nil && !item.skipped && !done.contains(day)
        }
        let available = monday.week.filter { $0 >= first && schedule.items[$0] == nil && !done.contains($0) }
        let count = min(available.count, target(track, in: monday) - done.count - kept.count)
        guard count > 0 else { return }
        let ideas = track.ideas
        let week = max(0, (monday.id - programStart.monday.id) / 7)
        let start = (week * track.defaults) % ideas.count
        let rotation = Array(ideas[start...] + ideas[..<start])
        let alreadyPlanned = Set(schedule.items.compactMap { day, item in
            day >= programStart ? item.choice?.ideaID : nil
        })
        let remaining = rotation.filter { !alreadyPlanned.contains($0.id) }
        let pool = remaining + rotation
        for index in 0..<count {
            let day = available[index * available.count / count]
            schedule.items[day] = PlanItem(choice: pool[index].choice)
        }
    }

    mutating func setTarget(_ count: Int, for track: Track, today: Day = Day()) {
        guard (0...7).contains(count), count != target(track, in: today) else { return }
        let current = schedule(track, today)
        save(current)
        frequencies.removeAll { $0.track == track && $0.monday >= today.monday }
        frequencies.append(Frequency(track: track, monday: today.monday, days: count))
        for var week in schedules where week.track == track && week.monday >= today.monday {
            fill(&week, from: max(today, week.monday))
            save(week)
        }
    }

    private mutating func save(_ schedule: Schedule) {
        schedules.removeAll { $0.track == schedule.track && $0.monday == schedule.monday }
        schedules.append(schedule)
    }

    mutating func plan(_ item: PlanItem, for track: Track, on day: Day) {
        var week = schedule(track, day)
        var change = item
        change.edited = true
        week.items[day] = change
        save(week)
    }

    @discardableResult
    mutating func move(_ track: Track, from day: Day, to destination: Day) -> Bool {
        var source = item(track, on: day)
        guard day != destination, source.choice != nil,
              logs(track, on: day).isEmpty, logs(track, on: destination).isEmpty else { return false }
        let other = item(track, on: destination)
        source.skipped = false
        plan(other, for: track, on: day)
        plan(source, for: track, on: destination)
        return true
    }

    @discardableResult
    mutating func record(_ entry: Entry, today: Day = Day()) -> Bool {
        guard entry.day <= today, !entry.choice.title.trimmed.isEmpty,
              entry.minutes.map({ (1...1440).contains($0) }) ?? true else { return false }
        // Freeze the original recommendation before recording what actually happened.
        save(schedule(entry.track, entry.day))
        if let index = entries.firstIndex(where: { $0.id == entry.id }) {
            entries[index] = entry
        } else {
            entries.append(entry)
        }
        return true
    }

    mutating func delete(_ entry: Entry) {
        entries.removeAll { $0.id == entry.id }
    }

    func target(_ metric: Metric) -> Int {
        switch metric {
        case .course: 620
        case .stairs: 180
        case .pushUps: pushUpGoal
        case .grip: gripGoal
        }
    }

    func history(_ metric: Metric) -> [ResultEntry] {
        results.reversed().filter { $0.metric == metric }.sorted { $0.day > $1.day }
    }

    @discardableResult
    mutating func record(_ result: ResultEntry, today: Day = Day()) -> Bool {
        guard result.day <= today, result.metric.range.contains(result.value) else { return false }
        results.removeAll { $0.id == result.id }
        results.append(result)
        return true
    }

    mutating func delete(_ result: ResultEntry) {
        results.removeAll { $0.id == result.id }
    }
}

extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

import Foundation

// Standalone so the planner can be exercised without a phone or iOS host.
@main
struct PlannerChecks {
    static let monday = Day(Calendar(identifier: .gregorian).date(from: DateComponents(year: 2026, month: 12, day: 21))!)

    static func main() throws {
        try programStart()
        scheduling()
        moving()
        logging()
        metrics()
        try persistence()
        print("All planner checks passed.")
    }

    private static func programStart() throws {
        let vacation = monday.adding(-5)
        let fresh = Journal(joined: vacation)
        precondition(fresh.programStart == monday && monday.monday == monday)
        precondition(Journal(joined: monday.adding(3)).programStart == monday.adding(3))
        for track in Track.allCases {
            precondition(vacation.week.allSatisfy { fresh.item(track, on: $0).choice == nil })
            precondition(fresh.item(track, on: monday).choice == track.ideas[0].choice)
            precondition(monday.week.filter { fresh.item(track, on: $0).choice != nil }.count == track.defaults)
            precondition(fresh.item(track, on: monday.adding(7)).choice == track.ideas[track.defaults].choice)
        }

        // Recreate a build 7 journal with cached weeks, edits and a vacation log.
        let file = JournalFile(url: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        defer { try? FileManager.default.removeItem(at: file.url) }
        var old = fresh
        old.setProgramStart(vacation, today: vacation)
        old.setTarget(4, for: .workout, today: vacation)
        old.record(Entry(track: .meal, day: vacation, choice: Choice(title: "Tacos")), today: vacation)
        old.record(ResultEntry(metric: .grip, day: vacation, value: 32), today: vacation)
        let custom = PlanItem(choice: Choice(title: "Swim"))
        old.plan(custom, for: .workout, on: monday.adding(6))
        var checked = old.item(.workout, on: vacation)
        checked.checked.insert(0)
        old.plan(checked, for: .workout, on: vacation)
        var json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(old)) as! [String: Any]
        json.removeValue(forKey: "selectedStart")
        try JSONSerialization.data(withJSONObject: json).write(to: file.url)

        var journal = try file.load()
        precondition(journal.joined == vacation && journal.programStart == monday)
        precondition(journal.entries == old.entries && journal.results == old.results)
        precondition(journal.item(.workout, on: vacation).checked == [0])
        precondition(journal.item(.workout, on: monday.adding(6)).choice == custom.choice)
        precondition(journal.target(.workout, in: monday) == 4)
        for track in Track.allCases {
            precondition(journal.completed(track, in: vacation) == 0)
            precondition(vacation.week.filter { $0 > vacation }.allSatisfy { journal.item(track, on: $0).choice == nil })
            precondition(journal.item(track, on: monday).choice == track.ideas[0].choice)
        }

        let later = monday.adding(2)
        journal.setProgramStart(later, today: vacation)
        journal.setTarget(3, for: .meal, today: vacation)
        journal.record(Entry(track: .meal, day: monday, choice: Choice(title: "Pasta")), today: monday)
        try file.save(journal)
        journal = try file.load()
        precondition(journal.programStart == later)
        precondition(journal.completed(.meal, in: later) == 0)
        precondition(journal.item(.meal, on: monday).choice == nil)
        precondition(journal.item(.workout, on: monday).choice == nil)
        precondition(journal.item(.meal, on: later).choice == Idea.meals[0].choice)
        precondition(later.week.filter { journal.item(.meal, on: $0).choice != nil }.count == 3)
        journal.setProgramStart(monday, today: monday)
        precondition(journal.item(.workout, on: monday).choice == Idea.workouts[0].choice)
        precondition(journal.completed(.meal, in: monday) == 1)
        journal.setProgramStart(later, today: monday.adding(1))
        precondition(journal.programStart == monday)
        print("Passed vacation, first-week rotation, date changes and existing journal migration.")
    }

    private static func scheduling() {
        let start = monday.adding(1)
        precondition(start.monday == monday && start.week.last == monday.adding(6))
        precondition(monday.adding(-1).monday == monday.adding(-7))
        precondition(monday.adding(21).monday == monday.adding(21))
        var journal = Journal(joined: start)
        for track in Track.allCases {
            precondition(journal.item(track, on: monday).choice == nil)
            precondition(journal.item(track, on: start).choice != nil)
            for n in 0...7 {
                journal.setTarget(n, for: track, today: start)
                let next = start.adding(7).week
                let count = next.filter { journal.item(track, on: $0).choice != nil }.count
                precondition(count == n)
            }
            let other: Track = track == .workout ? .meal : .workout
            precondition(journal.target(other, in: start) == other.defaults)
            journal.setTarget(track.defaults, for: track, today: start)
        }
        let lastWeek = start.week.map { journal.item(.workout, on: $0) }
        journal.setTarget(1, for: .workout, today: start.adding(7))
        precondition(journal.target(.workout, in: start) == 3)
        precondition(start.week.map { journal.item(.workout, on: $0) } == lastWeek)
        let sunday = monday.adding(6)
        let partial = Journal(joined: sunday)
        precondition(sunday.week.filter { partial.item(.meal, on: $0).choice != nil } == [sunday])
        var adjusted = Journal(joined: monday)
        let planned = adjusted.item(.workout, on: monday).choice!
        adjusted.record(Entry(track: .workout, day: monday, choice: planned), today: monday)
        adjusted.setTarget(5, for: .workout, today: monday.adding(1))
        let choices = monday.week.compactMap { adjusted.item(.workout, on: $0).choice?.ideaID }
        precondition(choices.count == 5 && Set(choices).count == 5)
        for event in Event.allCases {
            precondition(Idea.workouts.contains { $0.events.contains(event) })
        }
        precondition(Set((Idea.meals + Idea.workouts).map(\.id)).count == Idea.meals.count + Idea.workouts.count)
        print("Passed weekly schedules, partial weeks, pauses, history and eight-event coverage.")
    }

    private static func moving() {
        var journal = Journal(joined: monday)
        let first = journal.item(.workout, on: monday)
        let second = journal.item(.workout, on: monday.adding(2))
        precondition(first.choice != nil && second.choice != nil)
        precondition(journal.move(.workout, from: monday, to: monday.adding(2)))
        precondition(journal.item(.workout, on: monday).choice == second.choice)
        precondition(journal.item(.workout, on: monday.adding(2)).choice == first.choice)
        let nextTuesday = monday.adding(8)
        precondition(journal.move(.workout, from: monday, to: nextTuesday))
        precondition(journal.item(.workout, on: monday).choice == nil)
        precondition(journal.item(.workout, on: nextTuesday).choice == second.choice)
        journal.setTarget(0, for: .workout, today: monday)
        precondition(journal.item(.workout, on: nextTuesday).choice == second.choice)
        var skipped = first
        skipped.skipped = true
        journal.plan(skipped, for: .workout, on: monday)
        journal.setTarget(4, for: .workout, today: monday)
        precondition(journal.item(.workout, on: monday).skipped)
        journal.plan(first, for: .workout, on: monday)
        precondition(!journal.item(.workout, on: monday).skipped)
        print("Passed swaps, moves, skip, restore and keeping manual changes.")
    }

    private static func logging() {
        for track in Track.allCases {
            var journal = Journal(joined: monday)
            let original = journal.item(track, on: monday)
            let today = monday.adding(3)
            var entry = Entry(track: track, day: monday, choice: Choice(title: "Changed plans"))
            precondition(journal.record(entry, today: today))
            precondition(journal.item(track, on: monday) == original)
            precondition(journal.completed(track, in: monday) == 1)
            precondition(!journal.move(track, from: monday, to: today))
            precondition(!journal.move(track, from: monday.adding(2), to: monday))
            let extra = Entry(track: track, day: monday, choice: Choice(title: "Extra"))
            precondition(journal.record(extra, today: today))
            precondition(journal.logs(track, on: monday).count == 2)
            precondition(journal.completed(track, in: monday) == 1)
            entry.day = today.adding(1)
            precondition(!journal.record(entry, today: today))
            entry.day = today
            entry.notes = "Corrected the day"
            precondition(journal.record(entry, today: today))
            precondition(journal.completed(track, in: monday) == 2 && journal.entries.count == 2)
            journal.setTarget(0, for: track, today: today)
            precondition(journal.entries.contains(entry))
            journal.delete(entry)
            journal.delete(extra)
            precondition(journal.entries.isEmpty && journal.item(track, on: monday) == original)
            precondition(!journal.record(Entry(track: track, day: today, choice: Choice(title: "  ")), today: today))
            let own = PlanItem(choice: Choice(title: "My own plan"))
            journal.plan(own, for: track, on: today)
            precondition(journal.item(track, on: today).choice == own.choice)
        }
        print("Passed substitute, extra and backdated logs, edits, deletion and validation for both tracks.")
    }

    private static func metrics() {
        var journal = Journal(joined: monday)
        let today = monday.adding(2)
        let limit = journal.target(.course)
        precondition(limit == 620 && Metric.course.format(limit) == "10:20")
        precondition(journal.target(.stairs) == 180)
        precondition(Metric.course.progress(621, target: limit) < 1)
        precondition(Metric.course.progress(619, target: limit) == 1)
        precondition(Metric.course.comparison(620, target: limit) == "Right at the time limit")
        precondition(Metric.stairs.progress(90, target: 180) == 0.5)
        precondition(!journal.record(ResultEntry(metric: .course, day: today, value: 1), today: today))
        var recent = ResultEntry(metric: .pushUps, day: today, value: 11)
        precondition(journal.record(recent, today: today))
        precondition(journal.record(ResultEntry(metric: .pushUps, day: monday, value: 3), today: today))
        precondition(journal.history(.pushUps).first == recent)
        recent.value = 12
        precondition(journal.record(recent, today: today))
        precondition(journal.history(.pushUps).count == 2 && journal.history(.pushUps).first == recent)
        journal.delete(recent)
        precondition(journal.history(.pushUps).first?.value == 3)
        print("Passed CPAT comparisons, personal goals and check-in history.")
    }

    private static func persistence() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = JournalFile(url: folder.appendingPathComponent("test.json"))
        var journal = try file.load()
        let day = journal.programStart
        let next = day.adding(7)
        journal.setTarget(2, for: .meal, today: day)
        journal.gripGoal = 42
        var workout = journal.item(.workout, on: day)
        workout.checked.insert(0)
        journal.plan(workout, for: .workout, on: day)
        precondition(journal.completed(.workout, in: day) == 0)
        precondition(journal.move(.workout, from: day, to: next))
        journal.plan(PlanItem(choice: Choice(title: "Leftovers")), for: .meal, on: next)
        journal.record(Entry(track: .meal, day: day, choice: Choice(title: "Soup")), today: day)
        journal.record(ResultEntry(metric: .grip, day: day, value: 32), today: day)
        try file.save(journal)
        let saved = try file.load()
        precondition(saved.entries == journal.entries && saved.results == journal.results)
        precondition(saved.gripGoal == 42 && saved.target(.meal, in: next) == 2)
        precondition(saved.item(.meal, on: next) == journal.item(.meal, on: next))
        let resumed = saved.item(.workout, on: next)
        precondition(resumed.inProgress && resumed.checked == [0])
        let partial = resumed.draft(for: .workout, on: next)
        precondition(partial?.notes == workout.choice?.idea?.steps.first && partial?.minutes == nil)
        let corrupt = Data("unreadable journal".utf8)
        try corrupt.write(to: file.url)
        do {
            _ = try file.load()
            preconditionFailure("Unexpectedly replaced an unreadable journal")
        } catch is DecodingError {
            let preserved = try Data(contentsOf: file.url)
            precondition(preserved == corrupt)
        }
        print("Passed local storage round trip and unreadable file preservation.")
    }
}

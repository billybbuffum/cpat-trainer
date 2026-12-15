import Foundation

enum Event: Int, CaseIterable, Identifiable {
    case stairs = 1, hose, carry, ladder, entry, search, rescue, ceiling
    var id: Int { rawValue }

    var title: String {
        switch self {
        case .stairs: "Stair climb"
        case .hose: "Hose drag"
        case .carry: "Equipment carry"
        case .ladder: "Ladder raise and extension"
        case .entry: "Forcible entry"
        case .search: "Search"
        case .rescue: "Rescue"
        case .ceiling: "Ceiling breach and pull"
        }
    }

    var description: String {
        switch self {
        case .stairs: "Warm up for 20 seconds at 50 steps/min, then climb for 3 minutes at 60 steps/min. The clock starts after the warm-up."
        case .hose: "Advance the hose 75 ft, turn for another 25 ft, then kneel and pull the hose to the 50 ft mark."
        case .carry: "Take down two saws, carry one in each hand 75 ft out and 75 ft back, then replace them."
        case .ladder: "Raise a 24 ft ladder, then extend and lower the sliding section of a second ladder under control."
        case .entry: "Strike the designated simulator with a 10 lb sledgehammer until the signal sounds."
        case .search: "Crawl through an enclosed, dark maze with turns, obstacles and narrower passages."
        case .rescue: "Drag a 165 lb mannequin 35 ft around a marker and another 35 ft back across the finish."
        case .ceiling: "Complete four rounds on the ceiling simulator. Each round has three upward pushes and five downward pulls."
        }
    }
}

enum Metric: String, CaseIterable, Codable, Identifiable {
    case course, stairs, pushUps, grip
    var id: Self { self }
    var personal: Bool { self == .pushUps || self == .grip }
    var timed: Bool { self == .course || self == .stairs }

    var title: String {
        switch self {
        case .course: "Full practice run"
        case .stairs: "Stair endurance"
        case .pushUps: "Push-ups"
        case .grip: "Farmer’s hold"
        }
    }

    var detail: String {
        switch self {
        case .course: "Enter the time for all eight events, including transitions, at a supervised practice. The time limit is 10:20. Only a licensed test can determine a pass."
        case .stairs: "Record continuous time at 60 steps per minute, excluding warm-up. The CPAT stair event lasts 3 minutes. Note your practice load so you can compare sessions."
        case .pushUps: "Count controlled reps in one set. Use the same variation each time and note any incline. This is a personal strength goal."
        case .grip: "Time a comfortable two-handed dumbbell hold in seconds. Stop before your grip slips. Record the weight per hand for comparison. This is a personal grip goal."
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .course: 181...3599
        case .stairs: 1...3599
        case .pushUps: 0...999
        case .grip: 0...3599
        }
    }

    func format(_ value: Int) -> String {
        if timed { return String(format: "%d:%02d", value / 60, value % 60) }
        return self == .grip ? "\(value) sec" : "\(value) \(value == 1 ? "rep" : "reps")"
    }

    func progress(_ value: Int, target: Int) -> Double {
        let ratio = self == .course ? Double(target) / Double(value) : Double(value) / Double(target)
        return min(1, max(0, ratio))
    }

    func comparison(_ value: Int, target: Int) -> String {
        if self == .course {
            if value == target { return "Right at the time limit" }
            return "\(format(abs(value - target))) \(value < target ? "under" : "over") the limit"
        }
        if value >= target { return personal ? "Goal reached" : "Practice duration reached" }
        return "\(format(target - value)) to go"
    }
}

struct ResultEntry: Codable, Identifiable, Equatable {
    var id = UUID()
    var metric: Metric
    var day: Day
    var value: Int
    var notes = ""
}

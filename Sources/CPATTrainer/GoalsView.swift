import SwiftUI
import Charts

struct GoalsView: View {
    var body: some View {
        Page {
            PageHeader(caption: "CPAT prep", title: "Goals") { Sticker(image: Artwork.badge, size: 66) }
            NavigationLink { FieldGuide() } label: {
                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Field guide", systemImage: "book.fill").eyebrow()
                        Text("8 events in 10:20").font(.title2.bold())
                        Text("Explore the course and Oregon hiring links.").font(.subheadline)
                    }
                    Spacer()
                    Forward()
                }
                .padding(18).background(Color.biscuit, in: RoundedRectangle(cornerRadius: 22))
            }
            .buttonStyle(.plain)

            metricGroup(title: "CPAT practice", detail: "Compare practice times with the course clock. Only an official test can certify a pass.", personal: false)
            metricGroup(title: "Personal goals", detail: "Set your own strength targets. The CPAT has no separate push-up or grip minimum.", personal: true)
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func metricGroup(title: String, detail: String, personal: Bool) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title).font(.title2.bold()).accessibilityAddTraits(.isHeader)
            Text(detail).font(.subheadline).foregroundStyle(Color.quiet)
            ForEach(Metric.allCases.filter { $0.personal == personal }) { metric in
                NavigationLink { MetricDetail(metric: metric) } label: {
                    MetricCard(metric: metric, showsArrow: true)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

private struct MetricCard: View {
    @EnvironmentObject private var store: StationStore
    let metric: Metric
    let showsArrow: Bool

    var body: some View {
        let latest = store.journal.history(metric).first
        let goal = store.journal.target(metric)
        let targetLabel = metric == .course ? "Limit" : metric == .stairs ? "Duration" : "Goal"
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(metric.title).font(.headline.bold())
                Spacer()
                if showsArrow { Forward() }
            }
            HStack(alignment: .firstTextBaseline) {
                Text(latest.map { metric.format($0.value) } ?? "—").font(.title2.bold())
                Spacer()
                Text("\(targetLabel) · \(metric.format(goal))").font(.subheadline.bold()).foregroundStyle(Color.quiet)
            }
            .monospacedDigit()
            ProgressView(value: latest.map { metric.progress($0.value, target: goal) } ?? 0)
                .tint(metric.personal ? Color.pine : .engine)
                .accessibilityHidden(true)
            if let latest {
                Text("\(latest.day.shortDate) · \(metric.comparison(latest.value, target: goal))")
                    .font(.subheadline.bold()).foregroundStyle(Color.pine)
            } else {
                Text(showsArrow ? "Add your first check-in" : "No check-ins yet")
                    .font(.subheadline.bold()).foregroundStyle(Color.engine)
            }
        }
        .panel()
        .accessibilityElement(children: .combine)
    }
}

private struct MetricDetail: View {
    @EnvironmentObject private var store: StationStore
    let metric: Metric
    @State private var draft: ResultEntry?
    @State private var editingGoal = false
    @State private var goalText = ""

    var body: some View {
        let history = store.journal.history(metric)
        Page {
            MetricCard(metric: metric, showsArrow: false)
            Text(metric.detail).font(.subheadline).foregroundStyle(Color.quiet)
            Button {
                draft = ResultEntry(metric: metric, day: store.today, value: 0)
            } label: { Label("Add check-in", systemImage: "plus.circle.fill") }
                .buttonStyle(PrimaryButton())
            if metric.personal {
                Button {
                    goalText = String(store.journal.target(metric))
                    editingGoal = true
                } label: {
                    Label("Edit goal", systemImage: "slider.horizontal.3")
                        .foregroundStyle(Color.engine).font(.headline).frame(maxWidth: .infinity, minHeight: 44)
                }
            }
            if history.count > 1 {
                resultChart(Array(history.prefix(12).reversed()))
            }
            if !history.isEmpty {
                Text("History").font(.title2.bold())
                ForEach(history) { result in
                    Button { draft = result } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(result.day.date.formatted(date: .abbreviated, time: .omitted)).font(.headline)
                                if !result.notes.isEmpty { Text(result.notes).foregroundStyle(Color.quiet) }
                            }
                            Spacer()
                            Text(metric.format(result.value)).font(.headline.monospacedDigit())
                            Forward()
                        }
                        .panel()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .navigationTitle(metric.title).navigationBarTitleDisplayMode(.inline)
        .sheet(item: $draft) { CheckInEditor(result: $0) }
        .alert("Set your goal", isPresented: $editingGoal) {
            TextField(metric == .grip ? "Seconds" : "Reps", text: $goalText).keyboardType(.numberPad)
            Button("Cancel", role: .cancel) {}
            Button("Save") {
                guard let goal = Int(goalText), (1...metric.range.upperBound).contains(goal) else { return }
                if metric == .grip { store.journal.gripGoal = goal } else { store.journal.pushUpGoal = goal }
            }
            .disabled(!(1...metric.range.upperBound).contains(Int(goalText) ?? 0))
        } message: {
            Text("Enter 1–\(metric.range.upperBound) \(metric == .grip ? "seconds" : "reps").")
        }
    }

    private func resultChart(_ results: [ResultEntry]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Last \(results.count) check-ins").font(.headline)
            Text(metric == .course ? "Faster times are lower." : "Higher values show progress.")
                .font(.caption).foregroundStyle(Color.quiet)
            Chart {
                ForEach(Array(results.enumerated()), id: \.element.id) { index, result in
                    LineMark(x: .value("Check-in", index), y: .value("Result", result.value))
                        .symbol(.circle).foregroundStyle(Color.pine)
                        .accessibilityLabel(result.day.shortDate)
                        .accessibilityValue(metric.format(result.value))
                }
                RuleMark(y: .value("Target", store.journal.target(metric)))
                    .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 4])).foregroundStyle(Color.engine)
            }
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine()
                    AxisValueLabel { if let amount = value.as(Int.self) { Text(metric.format(amount)) } }
                }
            }
            .frame(height: 145)
            HStack {
                Text(results.first?.day.shortDate ?? "")
                Spacer()
                Text("Target").foregroundStyle(Color.engine)
                Spacer()
                Text(results.last?.day.shortDate ?? "")
            }
            .font(.caption.bold())
        }
        .panel()
    }
}

private struct CheckInEditor: View {
    @EnvironmentObject private var store: StationStore
    @Environment(\.dismiss) private var dismiss
    @State var result: ResultEntry
    @State private var minutes = ""
    @State private var amount = ""
    @State private var removing = false

    private var editing: Bool { store.journal.results.contains { $0.id == result.id } }

    private var value: Int? {
        let metric = result.metric
        if metric.timed {
            guard !minutes.isEmpty || !amount.isEmpty,
                  let mins = Int(minutes.isEmpty ? "0" : minutes), (0...59).contains(mins),
                  let secs = Int(amount.isEmpty ? "0" : amount), (0...59).contains(secs) else { return nil }
            let seconds = mins * 60 + secs
            return metric.range.contains(seconds) ? seconds : nil
        }
        guard let count = Int(amount), metric.range.contains(count) else { return nil }
        return count
    }

    var body: some View {
        let metric = result.metric
        NavigationStack {
            Form {
                Section {
                    DatePicker("Date", selection: Binding(get: { result.day.date }, set: { result.day = Day($0) }),
                               in: ...store.today.date, displayedComponents: .date)
                    if metric.timed { field("Minutes", text: $minutes) }
                    field(metric == .pushUps ? "Reps" : "Seconds", text: $amount)
                } header: {
                    Text(metric.title)
                } footer: {
                    if value == nil && (!minutes.isEmpty || !amount.isEmpty) {
                        Text("Enter \(metric.format(metric.range.lowerBound)) to \(metric.format(metric.range.upperBound))" + (metric.timed ? " with 0–59 seconds." : "."))
                    } else {
                        Text(metric.detail)
                    }
                }
                Section("Conditions") {
                    TextField("Load, variation or notes", text: $result.notes, axis: .vertical).lineLimit(2...6)
                }
                if editing { Button("Delete check-in", role: .destructive) { removing = true } }
            }
            .sheetForm()
            .navigationTitle(editing ? "Edit check-in" : "New check-in").navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if editing {
                    if metric.timed { minutes = String(result.value / 60) }
                    amount = String(metric.timed ? result.value % 60 : result.value)
                }
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        guard let value else { return }
                        result.value = value
                        if store.journal.record(result, today: store.today) { dismiss() }
                    }
                    .disabled(value == nil)
                }
            }
            .confirmationDialog("Delete this check-in?", isPresented: $removing, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    store.journal.delete(result)
                    dismiss()
                }
            }
        }
    }

    private func field(_ label: String, text: Binding<String>) -> some View {
        HStack {
            Text(label)
            TextField("0", text: text).multilineTextAlignment(.trailing).keyboardType(.numberPad)
        }
    }
}

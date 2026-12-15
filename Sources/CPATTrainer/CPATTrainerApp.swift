import SwiftUI

@main
struct CPATTrainerApp: App {
    private let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    private let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"

    var body: some Scene {
        WindowGroup {
            VStack(spacing: 12) {
                Image(systemName: "stopwatch.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.orange)
                    .accessibilityHidden(true)
                Text("CPAT Trainer")
                    .font(.largeTitle.bold())
                Text("Version \(version) · Build \(build)")
                    .font(.subheadline.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .padding()
        }
    }
}

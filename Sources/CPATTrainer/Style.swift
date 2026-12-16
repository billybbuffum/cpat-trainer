import SwiftUI

extension Color {
    private static func pair(_ light: Int, _ dark: Int) -> Color {
        Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((rgb >> 16) & 255) / 255,
                           green: CGFloat((rgb >> 8) & 255) / 255,
                           blue: CGFloat(rgb & 255) / 255, alpha: 1)
        })
    }

    static let paper = pair(0xFFFAF0, 0x18242B)
    static let card = pair(0xFFFFFF, 0x24343F)
    static let ink = pair(0x203548, 0xFFF5DF)
    static let quiet = pair(0x586675, 0xC1CCD3)
    static let rule = pair(0xE9DECD, 0x46545B)
    static let engine = pair(0xBD3526, 0xFF9786)
    static let pine = pair(0x116B60, 0x77D6BC)
    static let biscuit = pair(0xFFE7AA, 0x543F2A)
    static let redPaint = Color(red: 0.76, green: 0.20, blue: 0.13)
}

extension Track {
    var color: Color { self == .workout ? .engine : .pine }
    var icon: String { self == .workout ? "dumbbell.fill" : "fork.knife" }
    @MainActor var artwork: Image { self == .workout ? Artwork.workout : Artwork.meal }
    var openTitle: String { self == .workout ? "Rest day" : "Open menu" }
    var customAction: String { self == .workout ? "Log a different workout" : "Log a different meal" }
}

extension Day {
    var shortDate: String { date.formatted(.dateTime.month(.abbreviated).day()) }
    var fullDate: String { date.formatted(.dateTime.weekday(.wide).month(.wide).day()) }
    var weekday: String { date.formatted(.dateTime.weekday(.abbreviated)) }
    var number: String { date.formatted(.dateTime.day()) }
}

extension View {
    func panel(padding: CGFloat = 16, radius: CGFloat = 22) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.card, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Color.rule, lineWidth: 1))
            .shadow(color: .black.opacity(0.04), radius: 1, y: 2)
    }

    func eyebrow(_ color: Color = .engine) -> some View {
        self.font(.system(.caption, design: .rounded, weight: .heavy))
            .tracking(1.1).textCase(.uppercase).foregroundStyle(color)
    }

    func sheetForm() -> some View {
        self.scrollContentBackground(.hidden).background(Color.paper)
            .scrollDismissesKeyboard(.interactively)
            .fontDesign(.rounded)
    }
}

struct Page<Content: View>: View {
    @ViewBuilder var content: () -> Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18, content: content)
                .frame(maxWidth: 600)
                .padding(.horizontal, 18).padding(.vertical, 14)
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
        }
        .foregroundStyle(Color.ink)
        .fontDesign(.rounded)
        .background(Color.paper)
        .toolbarBackground(Color.paper, for: .navigationBar, .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
    }
}

@MainActor
enum Artwork {
    static let station = load("Station", fallback: "dog.fill")
    static let workout = load("Workout", fallback: "dumbbell.fill")
    static let meal = load("Meal", fallback: "fork.knife")
    static let badge = load("Badge", fallback: "shield.fill")

    // SwiftPM ships these as loose PNGs. Load each file once by its exact path.
    private static func load(_ name: String, fallback: String) -> Image {
        guard let path = Bundle.module.path(forResource: name, ofType: "png"),
              let image = UIImage(contentsOfFile: path) else {
            assertionFailure("Could not load \(name).png from the app resources")
            return Image(systemName: fallback)
        }
        return Image(uiImage: image).renderingMode(.original)
    }
}

struct Sticker: View {
    let image: Image
    var size: CGFloat = 64
    var body: some View {
        image.resizable().scaledToFit()
            .frame(width: size, height: size).accessibilityHidden(true)
    }
}

struct RoundIcon: View {
    let symbol: String
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 18, weight: .bold)).foregroundStyle(Color.ink)
            .frame(width: 42, height: 42)
            .background(Color.card, in: Circle())
            .overlay(Circle().strokeBorder(Color.rule))
            .frame(width: 44, height: 44)
            .contentShape(Circle())
    }
}

struct PageHeader<Actions: View>: View {
    let caption: String
    let title: String
    @ViewBuilder var actions: () -> Actions

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(caption).eyebrow()
                Text(title).font(.system(.largeTitle, design: .rounded, weight: .black))
                    .accessibilityAddTraits(.isHeader)
            }
            Spacer(minLength: 2)
            actions()
        }
    }
}

struct PrimaryButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline.bold())
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(.white)
            .background(Color.redPaint, in: RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

struct Forward: View {
    var body: some View {
        Image(systemName: "chevron.right").font(.subheadline.bold())
            .foregroundStyle(Color.quiet).accessibilityHidden(true)
    }
}

struct WeekMeter: View {
    let track: Track
    let count: Int
    let target: Int

    var body: some View {
        HStack(spacing: 8) {
            if target > 0 {
                HStack(spacing: 3) {
                    ForEach(0..<target, id: \.self) { index in
                        Capsule().fill(index < count ? track.color : track.color.opacity(0.15))
                    }
                }
                .frame(maxWidth: 80, maxHeight: 6)
                .frame(height: 6)
            }
            Text(target > 0 ? "\(count)/\(target) days" : "\(count) days · Paused")
                .font(.caption.bold()).foregroundStyle(Color.quiet)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(count) days logged this week. Weekly goal \(target).")
    }
}

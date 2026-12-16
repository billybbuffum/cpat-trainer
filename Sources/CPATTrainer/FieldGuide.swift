import SwiftUI

struct FieldGuide: View {
    var body: some View {
        Page {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Candidate Physical Ability Test").eyebrow()
                    Text("8 events · 10:20").font(.title.bold())
                }
                Spacer()
                Sticker(image: Artwork.badge, size: 72)
            }
            Text("One continuous clock covers all eight events and the walks between them. Candidates wear a 50 lb vest throughout, plus 25 lb on the stairs. Test loads are for supervised practice.")
            Text("Each event below includes a workout you can find under Swap workout. These exercises build skills for the course.")
                .font(.subheadline).foregroundStyle(Color.quiet)
            ForEach(Event.allCases) { event in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(String(event.rawValue)).font(.headline.bold())
                            .foregroundStyle(.white).frame(width: 32, height: 32)
                            .background(Color.redPaint, in: Circle())
                        Text(event.title).font(.headline.bold())
                    }
                    Text(event.description)
                    if let idea = Idea.workouts.first(where: { $0.events.contains(event) }) {
                        Label(idea.title, systemImage: "dumbbell.fill")
                            .font(.subheadline.bold()).foregroundStyle(Color.pine)
                    }
                }
                .panel()
            }
            VStack(alignment: .leading, spacing: 12) {
                Text("Applying in Oregon").font(.title2.bold())
                Text("Portland Fire & Rescue requires CPAT for entry-level applicants. Other departments may use a different physical test. Check the specific posting for accepted providers and deadlines.")
                source("Portland Fire & Rescue", "https://www.portland.gov/fire/join/frequently-asked-questions")
                source("Clackamas Fire hiring process", "https://clackamasfire.com/human-resources/process-and-qualifications/")
                source("IAFF test standards", "https://www.iaff.org/cpat/development-administration/")
                source("IAFF candidate waiver and event order", "https://www.iaff.org/wp-content/uploads/2026/04/2026-CPAT-Waiver-Form.pdf")
                source("CPAT event descriptions", "https://www.sa.gov/Directory/Departments/SAFD/Recruiting/Become-a-Firefighter/Candidate/CPAT")
                source("Candidate preparation guide", "https://virtual-pat.publicsafetytesting.com/storage/app/media/products/CPAT%20Candidate%20Prep%20Guide.pdf")
            }
            .panel()
        }
        .navigationTitle("CPAT field guide").navigationBarTitleDisplayMode(.inline)
    }

    private func source(_ title: String, _ url: String) -> some View {
        Link(destination: URL(string: url)!) {
            Label(title, systemImage: "arrow.up.right.square").foregroundStyle(Color.engine)
                .font(.subheadline.bold()).frame(minHeight: 36)
        }
    }
}

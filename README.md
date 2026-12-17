# CPAT Trainer

Station 8 is an iOS 17+ SwiftUI training journal for firefighter candidates. Spot the Dalmatian watches over the station. Tap the illustration to give Spot a pat.

## Planning a week

- **Station** shows the selected day and weekly progress. Use **Log** for anything you did, including a meal or workout that was never scheduled. Tap the clock to edit earlier logs. The sliders open weekly goals and show the installed version and build number.
- **Program start** defaults to Monday, December 21, 2026 for early installs, including existing journals. Later installs start on the day you first open the app. Use the sliders in **Weekly goals** to change the date up to and including day one. Before then, you can preview the first week and use **Log today** without affecting your weekly progress.
- **Workouts** and **Meals** start with three workout days and five meal days per Monday–Sunday week. Set either to 0–7 days. Zero pauses automatic suggestions. From the start date, each day with at least one log counts once per category. All additional entries stay in the journal.
- Open any day to swap a suggestion, make your own plan, skip, restore or move it. Moving onto a planned day swaps the two. Checked steps are saved as you go. Logging a substitute preserves the original plan. You can record a partial session, adjust minutes and add details like sets or weights.
- **Goals** compares practice results with the course clock and stair duration. Push-ups and timed farmer’s holds have editable personal goals. Every check-in supports notes, editing and deletion. After two entries, a chart shows up to twelve recent results.

The app stores plans, logs and check-ins together in an atomic JSON file in Application Support. No account or server is required. Deleting the app can remove its journal.

## Test references

[Portland Fire & Rescue](https://www.portland.gov/fire/join/frequently-asked-questions) uses CPAT for entry-level hiring. Oregon hiring processes vary, including [Clackamas Fire’s physical ability test](https://clackamasfire.com/human-resources/process-and-qualifications/). Check the current posting for testing providers and validity dates.

The field guide follows [IAFF standards](https://www.iaff.org/cpat/development-administration/), the [2026 candidate event list](https://www.iaff.org/wp-content/uploads/2026/04/2026-CPAT-Waiver-Form.pdf) and [event descriptions](https://www.sa.gov/Directory/Departments/SAFD/Recruiting/Become-a-Firefighter/Candidate/CPAT). The app offers original practice ideas and meal suggestions. Only an authorized provider can certify CPAT results. See the [candidate preparation guide](https://virtual-pat.publicsafetytesting.com/storage/app/media/products/CPAT%20Candidate%20Prep%20Guide.pdf) and USDA guidance for [storing](https://ask.fsis.usda.gov/article/How-do-I-handle-leftovers-safely) and [reheating](https://ask.fsis.usda.gov/article/What-methods-of-reheating-food-are-safe) leftovers.

## Planner checks

Run the Foundation-only checks on a Mac without a simulator.

```sh
swiftc Sources/CPATTrainer/Model/*.swift Tests/PlannerChecks.swift -o /tmp/CPATPlannerChecks
/tmp/CPATPlannerChecks
```

## Build

[Build](https://github.com/billybbuffum/cpat-trainer/actions/workflows/build.yml) runs on branch pushes and fork pull requests, excluding Markdown-only changes and the published branch. It uses SwiftPM and [xtool](https://xtool.sh) on macOS, stamps the run number into the app, checks the bundle and uploads `CPATTrainer-unsigned-ipa` with a SHA-256 checksum. This ad-hoc signature alone won't run on a stock iPhone.

To build locally on a Mac with Xcode and the iOS SDK installed, run the following from the repo root.

```sh
brew install xtool-org/tap/xtool
xtool dev build --ipa --configuration release
```

The output is `xtool/CPATTrainer.ipa`. Keep the product in `xtool.yml` aligned with `Package.swift`. Set the marketing version in `Config/Info.plist`.

## Enable development signing

1. In [Apple Developer](https://developer.apple.com/account/resources/), register the explicit iOS App ID `com.billy.cpattrainer` on the same team as Tippy. No extra capabilities are needed. Register any new iPhones by UDID. Devices already on that team need no further registration.
2. Add the following [Actions secrets](https://github.com/billybbuffum/cpat-trainer/settings/secrets/actions) from the original credentials used for Tippy. GitHub doesn't copy repository secrets between projects.

   | Secret | Value |
   | --- | --- |
   | `APPLE_CERT_P12_BASE64` | Base64 of the Apple Development certificate and private key exported as a .p12 |
   | `APPLE_CERT_PASSWORD` | Export password for that file |
   | `ASC_KEY_ID` | App Store Connect team API key ID |
   | `ASC_ISSUER_ID` | Issuer ID for the key |
   | `ASC_KEY_P8` | Complete multiline .p8 key including BEGIN and END lines |

   The API key needs access to Certificates, Identifiers & Profiles. Keep all credentials out of Git.
3. Choose **Build → Run workflow → main**. On main pushes and manual runs, fastlane regenerates the development profile with the registered devices. The signing job verifies the re-signed app and uploads `CPATTrainer-signed-ipa`. If the certificate or API private key is absent, only the unsigned artifact is produced.

## Install from Safari

Signed main builds replace the `gh-pages` branch with the installation site. **The IPA and embedded provisioning profile, including registered device IDs, are public.** Only provisioned phones can run the app.

After the first signed main build, open [Pages settings](https://github.com/billybbuffum/cpat-trainer/settings/pages) and choose **Deploy from a branch → gh-pages → / (root)**. Open [Install CPAT Trainer](https://billybbuffum.github.io/cpat-trainer/) in Safari on a registered iPhone, tap **Install CPAT Trainer**, then confirm. Enable Developer Mode in Settings → Privacy & Security and trust the developer if prompted.

For a signed test build without updating the site, run the workflow manually on a trusted branch other than main.

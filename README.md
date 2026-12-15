# CPAT Trainer

An iOS 17+ SwiftUI starter app for fire academy CPAT training. The first screen shows the installed version and build number so you can verify updates on a phone.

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

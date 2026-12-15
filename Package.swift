// swift-tools-version: 6.0

import PackageDescription

// xtool links the library into the app executable named in xtool.yml.
let package = Package(
    name: "CPATTrainer",
    platforms: [.iOS(.v17)],
    products: [.library(name: "CPATTrainer", targets: ["CPATTrainer"])],
    targets: [.target(name: "CPATTrainer", resources: [.copy("Resources/Dalmatian.png")])]
)

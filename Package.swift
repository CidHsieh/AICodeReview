// swift-tools-version: 6.0.3
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "AICodeReview",
    platforms: [.macOS(.v13)],
    dependencies: [
        .package(url: "https://github.com/MacPaw/OpenAI.git", from: "0.4.6")
    ],
    targets: [
        .executableTarget(
            name: "AICodeReview",
            dependencies: ["OpenAI"]
        )
    ]
)


// swift-tools-version: 5.9
import PackageDescription

// For other apps that show what the Apple TV draws. The apps in this repo do not
// use it: XcodeGen compiles Shared/ straight into them.
let package = Package(
    name: "Athanor",
    platforms: [.iOS(.v17), .macCatalyst(.v17), .macOS(.v14)],
    products: [.library(name: "AthanorMirror", targets: ["AthanorMirror"])],
    targets: [
        .target(
            name: "AthanorMirror",
            path: ".",
            exclude: ["Assets", "Saver", "TV", "Wallpaper", "Widget", "Scripts", "t3code", "Shared/Hosts",
                      "Shared/Core/SettingsStore.swift", "README.md", "AGENTS.md", "CLAUDE.md",
                      "LICENSE", "project.yml"],
            sources: ["Shared/Core", "Shared/Figures", "Mirror"]
        ),
    ]
)

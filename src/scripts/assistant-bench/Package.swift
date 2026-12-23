// swift-tools-version:6.2
import PackageDescription

// « HydroBar » porte le nom du module de l'app : les questions des tests, avec
// leur `@testable import HydroBar`, servent ici telles quelles.
let package = Package(
    name: "assistant-bench",
    platforms: [.macOS("15.1")],
    targets: [
        .target(name: "HydroBar"),
        .executableTarget(name: "AssistantBench", dependencies: ["HydroBar"]),
    ],
    swiftLanguageModes: [.v5]
)

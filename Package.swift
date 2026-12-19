// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "RemoteClaude",
    platforms: [
        .macOS(.v26)
    ],
    products: [
        .library(
            name: "RemoteClaudeCore",
            targets: ["RemoteClaudeCore"]
        ),
        .executable(
            name: "remote-claude-fixture-tests",
            targets: ["RemoteClaudeFixtureTests"]
        ),
        .executable(
            name: "remote-claude-donor-app",
            targets: ["RemoteClaudeDonorApp"]
        ),
        .executable(
            name: "remote-claude-menubar",
            targets: ["RemoteClaudeMenuBar"]
        ),
    ],
    targets: [
        .target(
            name: "RemoteClaudeCore"
        ),
        .executableTarget(
            name: "RemoteClaudeFixtureTests",
            dependencies: ["RemoteClaudeCore"]
        ),
        .executableTarget(
            name: "RemoteClaudeDonorApp",
            dependencies: ["RemoteClaudeCore"]
        ),
        .executableTarget(
            name: "RemoteClaudeMenuBar",
            dependencies: ["RemoteClaudeCore"]
        ),
    ]
)

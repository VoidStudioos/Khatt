// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Khatt",
    defaultLocalization: "en",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "KhattCore",
            targets: ["KhattCore"]
        )
    ],
    dependencies: [],
    targets: [
        .target(
            name: "KhattCore",
            path: "Khatt",
            exclude: [
                "App/KhattApp.swift",
                "App/Configuration/Info.plist",
                "App/Configuration/PrivacyInfo.xcprivacy"
            ],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "KhattTests",
            dependencies: ["KhattCore"],
            path: "KhattTests"
        )
    ]
)

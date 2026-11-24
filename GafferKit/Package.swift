// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "GafferKit",
    defaultLocalization: "en",
    platforms: [.iOS("26.0"), .macOS("26.0"), .visionOS("26.0")],
    products: [
        .library(name: "GafferWidgetKit", targets: ["GafferDomain", "GafferDesignSystem"]),
        .library(
            name: "GafferKit",
            targets: [
                "GafferDomain", "GafferData", "GafferCapture", "FeatureCore", "FeatureCamera",
                "FeatureSettings", "FeatureBridgeMac", "FeatureBridge", "AppShell",
            ]),
    ],
    dependencies: [
        .package(url: "https://github.com/airbnb/lottie-spm.git", from: "4.5.0")
    ],
    targets: [
        .target(name: "GafferDomain"),
        .target(name: "GafferData", dependencies: ["GafferDomain"]),
        .target(name: "GafferDesignSystem", resources: [.copy("Fonts")]),
        .target(name: "GafferCapture", dependencies: ["GafferDomain"]),
        .target(name: "GafferShare", dependencies: ["GafferDomain"]),
        .target(name: "GafferResource", resources: [.process("Assets")]),
        .target(
            name: "FeatureCore",
            dependencies: [
                "GafferDomain", "GafferDesignSystem", "GafferResource",
                .product(name: "Lottie", package: "lottie-spm"),
            ]),
        .target(
            name: "FeatureGuides",
            dependencies: ["GafferDomain", "GafferDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureCamera",
            dependencies: ["GafferDomain", "GafferDesignSystem", "FeatureCore", "GafferCapture"]),
        .target(
            name: "FeatureSettings",
            dependencies: ["GafferDomain", "GafferDesignSystem", "GafferResource", "FeatureCore"]),
        .target(
            name: "FeatureBridgeMac",
            dependencies: ["GafferDomain", "GafferDesignSystem", "FeatureCore"]),
        .target(
            name: "FeatureBridge",
            dependencies: ["GafferDomain", "GafferDesignSystem", "FeatureCore", "GafferShare"]),
        .target(
            name: "AppShell",
            dependencies: [
                "GafferDomain", "GafferData", "GafferDesignSystem", "GafferCapture", "FeatureCore",
                "FeatureGuides", "FeatureCamera", "FeatureSettings",
                .target(name: "FeatureBridgeMac", condition: .when(platforms: [.macOS])),
                .target(name: "FeatureBridge", condition: .when(platforms: [.iOS])),
            ]),
        .testTarget(name: "GafferDomainTests", dependencies: ["GafferDomain"]),
        .testTarget(name: "GafferDataTests", dependencies: ["GafferDomain", "GafferData"]),
        .testTarget(name: "GafferDesignSystemTests", dependencies: ["GafferDesignSystem"]),
        .testTarget(name: "GafferCaptureTests", dependencies: ["GafferDomain", "GafferCapture"]),
        .testTarget(name: "GafferShareTests", dependencies: ["GafferDomain", "GafferShare"]),
        .testTarget(name: "GafferResourceTests", dependencies: ["GafferResource"]),
        .testTarget(
            name: "FeatureCoreTests",
            dependencies: [
                "GafferDomain", "GafferData", "GafferDesignSystem", "GafferResource",
                "FeatureCore", .product(name: "Lottie", package: "lottie-spm"),
            ]),
        .testTarget(
            name: "FeatureGuidesTests",
            dependencies: ["GafferDomain", "GafferData", "FeatureCore", "FeatureGuides"]),
        .testTarget(
            name: "FeatureCameraTests",
            dependencies: ["GafferDomain", "GafferCapture", "FeatureCore", "FeatureCamera"]),
        .testTarget(
            name: "FeatureSettingsTests",
            dependencies: ["GafferDomain", "GafferData", "FeatureCore", "FeatureSettings"]),
        .testTarget(
            name: "FeatureBridgeMacTests",
            dependencies: ["GafferDomain", "FeatureCore", "FeatureBridgeMac"]),
        .testTarget(
            name: "FeatureBridgeTests",
            dependencies: ["GafferDomain", "GafferShare", "FeatureCore", "FeatureBridge"]),
        .testTarget(
            name: "AppShellTests",
            dependencies: [
                "GafferDomain", "GafferData", "GafferCapture", "FeatureCore", "FeatureCamera",
                "AppShell",
            ]),
    ]
)

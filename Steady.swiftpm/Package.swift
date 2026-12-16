// swift-tools-version: 5.9

// Open this folder (Steady.swiftpm) in Xcode 15+ or Swift Playgrounds 4.4+.
import PackageDescription
import AppleProductTypes

let package = Package(
    name: "Steady",
    platforms: [
        .iOS("17.0")
    ],
    products: [
        .iOSApplication(
            name: "Steady",
            targets: ["AppModule"],
            bundleIdentifier: "com.ifeorimolade.steady",
            displayVersion: "1.0",
            bundleVersion: "1",
            appIcon: .placeholder(icon: .sparkle),
            accentColor: .presetColor(.purple),
            supportedDeviceFamilies: [
                .pad,
                .phone
            ],
            supportedInterfaceOrientations: [
                .portrait,
                .landscapeRight,
                .landscapeLeft,
                .portraitUpsideDown(.when(deviceFamilies: [.pad]))
            ]
        )
    ],
    targets: [
        .executableTarget(
            name: "AppModule",
            path: "."
        )
    ]
)

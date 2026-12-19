// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PrayerScreen",
    platforms: [
        .macOS(.v14)
    ],
    targets: [
        .executableTarget(
            name: "PrayerScreen",
            path: "Sources/PrayerScreen",
            linkerSettings: [
                .linkedFramework("CoreLocation"),
                .linkedFramework("ServiceManagement")
            ]
        )
    ]
)

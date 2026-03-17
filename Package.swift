// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "SensorSounds",
    platforms: [.macOS(.v14)],
    targets: [
        .executableTarget(
            name: "SensorSounds",
            path: "Sources/SensorSounds",
            resources: [.copy("Resources/Sounds")],
            linkerSettings: [
                .linkedFramework("IOKit"),
                .linkedFramework("AVFoundation"),
                .linkedFramework("CoreAudio"),
            ]
        ),
        .testTarget(
            name: "SensorSoundsTests",
            dependencies: ["SensorSounds"],
            path: "Tests/SensorSoundsTests"
        ),
    ]
)

// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "Calendar",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "calcli", targets: ["Calendar"]),
        .library(name: "CalendarKit", targets: ["CalendarKit"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        .executableTarget(
            name: "Calendar",
            dependencies: [
                "CalendarKit",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ],
            linkerSettings: [
                .linkedFramework("EventKit"),
                .unsafeFlags([
                    "-Xlinker", "-sectcreate",
                    "-Xlinker", "__TEXT",
                    "-Xlinker", "__info_plist",
                    "-Xlinker", "Info.plist",
                ]),
            ]
        ),
        .target(
            name: "CalendarKit"
        ),
        .testTarget(
            name: "CalendarKitTests",
            dependencies: ["CalendarKit"]
        ),
    ]
)

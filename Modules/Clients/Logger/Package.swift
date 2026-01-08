// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "Logger",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "LoggerInterface", targets: ["LoggerInterface"]),
        .library(name: "Logger", targets: ["Logger"])
    ],
    targets: [
        .target(name: "LoggerInterface"),
        .target(
            name: "Logger",
            dependencies: [
                .target(name: "LoggerInterface")
            ]
        )
    ]
)

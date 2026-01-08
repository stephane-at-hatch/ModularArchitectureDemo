// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ModularNavigation",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ModularNavigation", targets: ["ModularNavigation"])
    ],
    targets: [
        .target(
            name: "ModularNavigation",
            dependencies: []
        )
    ]
)

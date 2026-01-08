// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ScreenC",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ScreenCViews", targets: ["ScreenCViews"]),
        .library(name: "ScreenC", targets: ["ScreenC"])
    ],
    dependencies: [
        // Add client dependencies as needed
        // .package(path: "../../Clients/Logger"),
        .package(path: "../../Utilities/ModularDependencyContainer"),
        .package(path: "../../Utilities/ModularNavigation"),
        .package(path: "../../Utilities/UIComponents"),
    ],
    targets: [
        .target(
            name: "ScreenCViews",
            dependencies: [
                .product(name: "UIComponents", package: "UIComponents"),
            ]
        ),
        .target(
            name: "ScreenC",
            dependencies: [
                .target(name: "ScreenCViews"),
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),
                .product(name: "ModularNavigation", package: "ModularNavigation"),
            ]
        )
    ]
)

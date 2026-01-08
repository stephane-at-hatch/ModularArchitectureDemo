// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ScreenD",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ScreenDViews", targets: ["ScreenDViews"]),
        .library(name: "ScreenD", targets: ["ScreenD"])
    ],
    dependencies: [
        // Add client dependencies as needed
        // .package(path: "../../Clients/Logger"),
        .package(path: "../../Utilities/ModularNavigation"),
        .package(path: "../../Utilities/ModularDependencyContainer"),
        .package(path: "../../Utilities/UIComponents"),
    ],
    targets: [
        .target(
            name: "ScreenDViews",
            dependencies: [
                .product(name: "ModularNavigation", package: "ModularNavigation"),
                .product(name: "UIComponents", package: "UIComponents"),
            ]
        ),
        .target(
            name: "ScreenD",
            dependencies: [
                .target(name: "ScreenDViews"),
                .product(name: "ModularNavigation", package: "ModularNavigation"),
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),
            ]
        )
    ]
)

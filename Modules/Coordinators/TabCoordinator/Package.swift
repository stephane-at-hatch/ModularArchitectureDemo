// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TabCoordinator",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TabCoordinator", targets: ["TabCoordinator"])
    ],
    dependencies: [
        .package(path: "../../Utilities/ModularNavigation"),
        .package(path: "../../Utilities/ModularDependencyContainer"),

        // Screens
        .package(path: "../../Screens/ScreenA"),
        .package(path: "../../Screens/ScreenC"),
        .package(path: "../../Screens/ScreenD"),
    ],
    targets: [
        .target(
            name: "TabCoordinator",
            dependencies: [
                .product(name: "ModularNavigation", package: "ModularNavigation"),
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),

                // Screens
                .product(name: "ScreenA", package: "ScreenA"),
                .product(name: "ScreenC", package: "ScreenC"),
                .product(name: "ScreenD", package: "ScreenD"),
            ]
        )
    ]
)

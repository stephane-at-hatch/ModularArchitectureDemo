// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AppCoordinator",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "AppCoordinator", targets: ["AppCoordinator"])
    ],
    dependencies: [
        .package(path: "../../Utilities/ModularDependencyContainer"),

        // Coordinators
         .package(path: "../../Coordinators/TabCoordinator"),
    ],
    targets: [
        .target(
            name: "AppCoordinator",
            dependencies: [
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),

                // Coordinators
                .product(name: "TabCoordinator", package: "TabCoordinator"),
            ]
        )
    ]
)

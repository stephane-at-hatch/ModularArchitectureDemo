// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ModularDependencyContainer",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ModularDependencyContainer", targets: ["ModularDependencyContainer"])
    ],
    dependencies: [
        .package(path: "../../Macros/DependencyContainer")
    ],
    targets: [
        .target(
            name: "ModularDependencyContainer",
            dependencies: [
                .product(name: "DependencyContainerMacros", package: "DependencyContainer")
            ]
        )
    ]
)

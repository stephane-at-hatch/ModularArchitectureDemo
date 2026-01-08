// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ScreenA",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ScreenAViews", targets: ["ScreenAViews"]),
        .library(name: "ScreenA", targets: ["ScreenA"])
    ],
    dependencies: [
        .package(path: "../../Clients/Logger"),
        .package(path: "../../Clients/TestClient"),
        .package(path: "../../Utilities/ModularDependencyContainer"),
        .package(path: "../../Utilities/ModularNavigation"),
        .package(path: "../../Utilities/UIComponents"),
        .package(path: "../ScreenB")
    ],
    targets: [
        .target(
            name: "ScreenAViews",
            dependencies: [
                .product(name: "TestClientInterface", package: "TestClient"),
                .product(name: "UIComponents", package: "UIComponents")
            ]
        ),
        .target(
            name: "ScreenA",
            dependencies: [
                .target(name: "ScreenAViews"),
                .product(name: "TestClientInterface", package: "TestClient"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),
                .product(name: "ModularNavigation", package: "ModularNavigation"),
                .product(name: "ScreenB", package: "ScreenB")
            ]
        )
    ]
)

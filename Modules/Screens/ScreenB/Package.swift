// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "ScreenB",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "ScreenBViews", targets: ["ScreenBViews"]),
        .library(name: "ScreenB", targets: ["ScreenB"])
    ],
    dependencies: [
        .package(path: "../../Clients/Logger"),
        .package(path: "../../Clients/TestClient"),
        .package(path: "../../Utilities/ModularDependencyContainer"),
        .package(path: "../../Utilities/ModularNavigation"),
        .package(path: "../../Utilities/UIComponents"),
    ],
    targets: [
        .target(
            name: "ScreenBViews",
            dependencies: [
                .product(name: "LoggerInterface", package: "Logger"),
                .product(name: "TestClientInterface", package: "TestClient"),
                .product(name: "UIComponents", package: "UIComponents"),
            ]
        ),
        .target(
            name: "ScreenB",
            dependencies: [
                .target(name: "ScreenBViews"),
                .product(name: "Logger", package: "Logger"),
                .product(name: "TestClient", package: "TestClient"),
                .product(name: "ModularDependencyContainer", package: "ModularDependencyContainer"),
                .product(name: "ModularNavigation", package: "ModularNavigation")
            ]
        )
    ]
)

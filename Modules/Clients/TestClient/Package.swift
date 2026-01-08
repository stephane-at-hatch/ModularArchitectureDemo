// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "TestClient",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "TestClientInterface", targets: ["TestClientInterface"]),
        .library(name: "TestClient", targets: ["TestClient"])
    ],
    targets: [
        .target(name: "TestClientInterface"),
        .target(
            name: "TestClient",
            dependencies: [
                .target(name: "TestClientInterface")
            ]
        )
    ]
)

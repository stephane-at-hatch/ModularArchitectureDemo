// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "UIComponents",
    platforms: [.iOS(.v17)],
    products: [
        .library(name: "UIComponents", targets: ["UIComponents"])
    ],
    dependencies: [
        .package(path: "../../Macros/Copyable")
    ],
    targets: [
        .target(
            name: "UIComponents",
            dependencies: [
                .product(name: "CopyableMacros", package: "Copyable")
            ]
        )
    ]
)

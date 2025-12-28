// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LiveViewNativeMusicKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14),
        .watchOS(.v10),
        .tvOS(.v17)
    ],
    products: [
        .library(
            name: "LiveViewNativeMusicKit",
            targets: ["LiveViewNativeMusicKit"]
        ),
    ],
    dependencies: [
        .package(
            url: "https://github.com/liveview-native/liveview-client-swiftui",
            branch: "main"
        )
    ],
    targets: [
        .target(
            name: "LiveViewNativeMusicKit",
            dependencies: [
                .product(name: "LiveViewNative", package: "liveview-client-swiftui"),
                .product(name: "LiveViewNativeStylesheet", package: "liveview-client-swiftui")
            ]
        ),
        .testTarget(
            name: "LiveViewNativeMusicKitTests",
            dependencies: ["LiveViewNativeMusicKit"]
        ),
    ]
)

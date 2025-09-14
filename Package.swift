// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PromoApp",
    platforms: [
        .iOS(.v17)
    ],
    products: [
        .library(
            name: "PromoApp",
            targets: ["PromoApp"]),
    ],
    dependencies: [
        .package(url: "https://github.com/scinfu/SwiftSoup.git", from: "2.6.0")
    ],
    targets: [
        .target(
            name: "PromoApp",
            dependencies: ["SwiftSoup"]),
        .testTarget(
            name: "PromoAppTests",
            dependencies: ["PromoApp"]),
    ]
)

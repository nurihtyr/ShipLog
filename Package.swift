// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShipLog",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(name: "ShipLog", targets: ["ShipLog"])
    ],
    targets: [
        .executableTarget(
            name: "ShipLog",
            path: "Sources/ShipLog"
        )
    ]
)

// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "AuroraCleaner",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .executable(name: "AuroraCleaner", targets: ["TempTidyMacApp"])
    ],
    targets: [
        .executableTarget(
            name: "TempTidyMacApp",
            path: "Sources/TempTidyMacApp"
        )
    ]
)

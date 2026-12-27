// swift-tools-version: 6.4
import PackageDescription

let useRemoteDeps = Context.environment["TAQUIN_USE_REMOTE_DEPS"] != nil

let esperluetteDep: Package.Dependency =
    useRemoteDeps
    ? .package(url: "https://github.com/g-cqd/Esperluette.git", from: "0.14.0")
    : .package(name: "Esperluette", path: "../../../family/Esperluette")

let package = Package(
    name: "TaquinSite",
    defaultLocalization: "en",
    platforms: [.macOS("15.6")],
    dependencies: [
        esperluetteDep
    ],
    targets: [
        .executableTarget(
            name: "TaquinSite",
            dependencies: [
                .product(name: "Esperluette", package: "Esperluette"),
                .product(name: "AmpersandCore", package: "Esperluette")
            ],
            swiftSettings: [
                .swiftLanguageMode(.v6),
                .treatAllWarnings(as: .error),
                .enableUpcomingFeature("ExistentialAny"),
                .enableUpcomingFeature("InferIsolatedConformances"),
                .enableUpcomingFeature("InternalImportsByDefault"),
                .enableUpcomingFeature("MemberImportVisibility")
            ]
        )
    ]
)

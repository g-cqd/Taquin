// swift-tools-version: 6.4
import PackageDescription

let useLocalDeps = Context.environment["ESPERLUETTE_LOCAL_DEPS"] != nil

let esperluetteDep: Package.Dependency =
    useLocalDeps
    ? .package(name: "Esperluette", path: "../../../family/Esperluette")
    : .package(url: "https://github.com/g-cqd/Esperluette.git", from: "0.8.0")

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
                .product(name: "Esperluette", package: "Esperluette")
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

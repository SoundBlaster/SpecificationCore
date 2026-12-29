// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import CompilerPluginSupport
import PackageDescription

// Let clients that pin SwiftSyntax 604 share one macro dependency on Swift 6.4.
// Older compilers keep the SwiftSyntax 601 range used by SpecificationCore 2.2.
#if compiler(>=6.4)
    let swiftSyntaxVersions = Version(601, 0, 0) ..< Version(605, 0, 0)
#else
    let swiftSyntaxVersions = Version(601, 0, 0) ..< Version(602, 0, 0)
#endif

let package = Package(
    name: "SpecificationCore",
    platforms: [
        .iOS(.v13),
        .macOS(.v10_15),
        .tvOS(.v13),
        .watchOS(.v6)
    ],
    products: [
        // Products define the executables and libraries a package produces, making them visible to other packages.
        .library(
            name: "SpecificationCore",
            targets: ["SpecificationCore"]
        )
    ],
    traits: [
        .trait(name: "AggressiveInlining", description: "Favor evaluation performance over compile time"),
        .default(enabledTraits: ["AggressiveInlining"]),
        .trait(name: "Tracing", description: "Emit opt-in specification evaluation traces")
    ],
    dependencies: [
        .package(
            url: "https://github.com/SoundBlaster/SpecificationTrace.git",
            exact: "0.1.0"
        ),
        .package(url: "https://github.com/swiftlang/swift-syntax", swiftSyntaxVersions),
        // Add swift-macro-testing for a simplified macro testing experience.
        .package(url: "https://github.com/pointfreeco/swift-macro-testing", from: "0.4.0"),
        // Add Swift-DocC Plugin for documentation generation
        .package(url: "https://github.com/apple/swift-docc-plugin", from: "1.0.0")
    ],
    targets: [
        // Targets are the basic building blocks of a package, defining a module or a test suite.
        // Targets can depend on other targets in this package and products from dependencies.

        // This is the macro implementation target. It can import SwiftSyntax.
        .macro(
            name: "SpecificationCoreMacros",
            dependencies: [
                .product(name: "SwiftSyntaxMacros", package: "swift-syntax"),
                .product(name: "SwiftCompilerPlugin", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax")
            ]
        ),

        // This is your main library target.
        // It depends on the macro target to use the macros.
        .target(
            name: "SpecificationCore",
            dependencies: [
                "SpecificationCoreMacros",
                .product(
                    name: "SpecificationTrace",
                    package: "SpecificationTrace",
                    condition: .when(traits: ["Tracing"])
                )
            ]
        ),

        // This is your test target.
        // We've streamlined the dependencies for a cleaner testing setup.
        .testTarget(
            name: "SpecificationCoreTests",
            dependencies: [
                "SpecificationCore",
                .product(
                    name: "SpecificationTrace",
                    package: "SpecificationTrace",
                    condition: .when(traits: ["Tracing"])
                ),
                // This product provides a convenient API for testing macro expansion.
                .product(name: "MacroTesting", package: "swift-macro-testing"),
                // Access macro types for MacroTesting
                "SpecificationCoreMacros",
                // Apple macro test support for diagnostics and expansions
                .product(name: "SwiftSyntaxMacrosTestSupport", package: "swift-syntax")
            ]
        )
    ],
    swiftLanguageModes: [.v5]
)

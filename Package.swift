// swift-tools-version: 5.7

import PackageDescription

let package = Package(
    name: "Cepheus",
    defaultLocalization: "en",
    platforms: [
        .watchOS(.v9)
    ],
    products: [
        .library(
            name: "Cepheus",
            targets: ["Cepheus"]),
    ],
    targets: [
        .target(
            name: "Cepheus",
            resources: [
                .process("Resources/Localizable.xcstrings"),
                .copy("Resources/EmojiDictionary.plist"),
                .copy("Resources/Notices"),
                .copy("Resources/Phrases.tsv"),
                .copy("Resources/FlyWords.tsv"),
                .copy("Resources/Japanese.tsv"),
                .copy("Resources/Wubi86.tsv"),
                .copy("Resources/Flypy.tsv"),
                .copy("Resources/Traditional.tsv"),
                .copy("Resources/Zhuyin.tsv"),
                .copy("Resources/Cangjie.tsv"),
                .copy("Resources/Quick.tsv"),
                .copy("Resources/PinyinDictionary.plist")
            ]
        ),
        .testTarget(name: "CepheusTests", dependencies: ["Cepheus"]),
    ]
)

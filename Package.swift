// swift-tools-version: 6.2

import PackageDescription

let package = Package(
    name: "AyOSVoice",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .library(name: "AyOSVoiceCore", targets: ["AyOSVoiceCore"]),
        .executable(name: "AyOSVoice", targets: ["AyOSVoice"])
    ],
    dependencies: [
        .package(url: "https://github.com/Blaizzy/mlx-audio-swift.git", revision: "3f6b0553188a921f635df54b5e20442001037336"),
        .package(url: "https://github.com/ml-explore/mlx-swift.git", .upToNextMinor(from: "0.31.4")),
        .package(url: "https://github.com/ml-explore/mlx-swift-lm.git", .upToNextMinor(from: "3.31.3")),
        .package(url: "https://github.com/huggingface/swift-huggingface.git", .upToNextMajor(from: "0.8.1")),
        .package(url: "https://github.com/huggingface/swift-transformers.git", .upToNextMajor(from: "1.1.6"))
    ],
    targets: [
        .target(
            name: "AyOSVoiceCore"
        ),
        .executableTarget(
            name: "AyOSVoice",
            dependencies: [
                "AyOSVoiceCore",
                .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXAudioSTT", package: "mlx-audio-swift"),
                .product(name: "MLXLLM", package: "mlx-swift-lm"),
                .product(name: "MLXLMCommon", package: "mlx-swift-lm"),
                .product(name: "MLXHuggingFace", package: "mlx-swift-lm"),
                .product(name: "HuggingFace", package: "swift-huggingface"),
                .product(name: "Tokenizers", package: "swift-transformers")
            ],
            exclude: ["Resources/Info.plist"]
        ),
        .executableTarget(
            name: "AyOSVoiceCoreSmokeTests",
            dependencies: ["AyOSVoiceCore"]
        )
    ]
)

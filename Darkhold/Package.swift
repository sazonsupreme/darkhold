// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "Darkhold",
    platforms: [
        .macOS(.v14),
        .iOS(.v17)
    ],
    products: [
        .executable(name: "Darkhold", targets: ["Darkhold"])
    ],
    dependencies: [
        // On-device speech-to-text (MIT License)
        // https://github.com/argmaxinc/WhisperKit
        .package(url: "https://github.com/argmaxinc/WhisperKit.git", from: "0.9.0"),

        // On-device LLM inference on Apple Silicon (MIT License)
        // https://github.com/ml-explore/mlx-swift
        .package(url: "https://github.com/ml-explore/mlx-swift.git", from: "0.18.0"),

        // MLX LLM utilities for model loading and generation
        // https://github.com/ml-explore/mlx-swift-examples
        .package(url: "https://github.com/ml-explore/mlx-swift-examples.git", from: "1.0.0"),
    ],
    targets: [
        .executableTarget(
            name: "Darkhold",
            dependencies: [
                .product(name: "WhisperKit", package: "WhisperKit"),
                .product(name: "MLX", package: "mlx-swift"),
                .product(name: "MLXLLM", package: "mlx-swift-examples"),
                .product(name: "MLXLMCommon", package: "mlx-swift-examples"),
            ],
            path: "Sources",
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "DarkholdTests",
            dependencies: ["Darkhold"],
            path: "Tests"
        )
    ]
)

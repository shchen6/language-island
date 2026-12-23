// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "LocalInference",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [.library(name: "IslandLlama", targets: ["IslandLlama"])],
    targets: [
        .binaryTarget(
            name: "llama",
            url: "https://github.com/ggml-org/llama.cpp/releases/download/b13604/llama-b13604-xcframework.zip",
            checksum: "dc5cee01ca32f2921873429001ddd825ebb40c3cbc85044fe9f87a3f3f8480ca"
        ),
        .target(name: "IslandLlama", dependencies: ["llama"])
    ]
)

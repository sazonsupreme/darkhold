import Foundation
#if canImport(MLX)
import MLX
import MLXLMCommon
import MLXLLM
#endif

/// On-device LLM inference using Apple's MLX framework (open-source).
/// Runs entirely locally on Apple Silicon — no data leaves the device.
actor LocalLLMService {

    enum LLMError: Error, LocalizedError {
        case modelNotLoaded
        case generationFailed(String)
        case modelNotAvailable(String)

        var errorDescription: String? {
            switch self {
            case .modelNotLoaded:
                return "LLM model not loaded. Call loadModel() first."
            case .generationFailed(let reason):
                return "Text generation failed: \(reason)"
            case .modelNotAvailable(let name):
                return "Model '\(name)' is not available. Download it first."
            }
        }
    }

    /// Recommended models from mlx-community on HuggingFace.
    enum RecommendedModel: String, CaseIterable, Sendable {
        case phi3Mini = "mlx-community/Phi-3-mini-4k-instruct-4bit"
        case llama3_8b = "mlx-community/Meta-Llama-3-8B-Instruct-4bit"
        case mistral7b = "mlx-community/Mistral-7B-Instruct-v0.3-4bit"
        case gemma2b = "mlx-community/gemma-2-2b-it-4bit"

        var displayName: String {
            switch self {
            case .phi3Mini: return "Phi-3 Mini (2GB, fast)"
            case .llama3_8b: return "Llama 3 8B (4.5GB, balanced)"
            case .mistral7b: return "Mistral 7B (4GB, balanced)"
            case .gemma2b: return "Gemma 2B (1.5GB, smallest)"
            }
        }
    }

    private(set) var isModelLoaded = false
    private(set) var currentModel: String?

    #if canImport(MLX)
    private var modelContainer: ModelContainer?
    #endif

    // MARK: - Model Management

    /// Load an MLX model. Downloads from HuggingFace on first use, then cached.
    func loadModel(_ model: RecommendedModel = .phi3Mini) async throws {
        #if canImport(MLX)
        let modelConfig = ModelConfiguration(id: model.rawValue)
        modelContainer = try await LLMModelFactory.shared.loadContainer(configuration: modelConfig)
        isModelLoaded = true
        currentModel = model.rawValue
        #else
        print("[LocalLLMService] MLX not available. Add mlx-swift package dependency.")
        throw LLMError.modelNotLoaded
        #endif
    }

    // MARK: - Text Generation

    /// Generate text from a prompt using the loaded model.
    func generate(prompt: String, maxTokens: Int = 1024, temperature: Float = 0.7) async throws -> String {
        #if canImport(MLX)
        guard let container = modelContainer else {
            throw LLMError.modelNotLoaded
        }

        let result = try await container.perform { context in
            let input = try await context.processor.prepare(input: .init(prompt: prompt))
            var output = ""
            var tokenCount = 0

            for try await token in try context.model.generate(input: input, parameters: .init(temperature: temperature)) {
                let text = context.tokenizer.decode(tokens: [token])
                output += text
                tokenCount += 1
                if tokenCount >= maxTokens { break }
            }

            return output
        }

        return result
        #else
        throw LLMError.modelNotLoaded
        #endif
    }

    /// Generate a response with a system prompt (chat format).
    func chat(system: String, user: String, maxTokens: Int = 1024) async throws -> String {
        let prompt = """
        <|system|>
        \(system)
        <|end|>
        <|user|>
        \(user)
        <|end|>
        <|assistant|>
        """
        return try await generate(prompt: prompt, maxTokens: maxTokens, temperature: 0.3)
    }
}

import Foundation
import FoundationModels
import SwiftData
import SwiftUI

@MainActor
@Observable
final class ChatViewModel {
    private(set) var isGenerating = false
    private(set) var errorMessage: String?
    private(set) var modelAvailability: SystemLanguageModel.Availability = .available

    private var session: LanguageModelSession?
    private var modelContext: ModelContext

    var currentSessionID: PersistentIdentifier?

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
        checkAvailability()
    }

    // MARK: - Availability

    func checkAvailability() {
        modelAvailability = SystemLanguageModel.default.availability
    }

    var isModelReady: Bool {
        if case .available = modelAvailability { return true }
        return false
    }

    var availabilityDescription: String {
        switch modelAvailability {
        case .available:
            return "On-Device Model Ready"
        case .unavailable(let reason):
            switch reason {
            case .deviceNotEligible:
                return "This device does not support on-device AI."
            case .appleIntelligenceNotEnabled:
                return "Enable Apple Intelligence in Settings → Apple Intelligence & Siri."
            case .modelNotReady:
                return "Model is downloading or not ready yet. Try again later."
            @unknown default:
                return "Model unavailable."
            }
        @unknown default:
            return "Unknown availability state."
        }
    }

    // MARK: - Session Management

    func startNewSession(title: String = "New Chat") -> ChatSession {
        let chatSession = ChatSession(title: title)
        modelContext.insert(chatSession)
        currentSessionID = chatSession.persistentModelID
        session = LanguageModelSession()
        return chatSession
    }

    func loadSession(_ chatSession: ChatSession) {
        currentSessionID = chatSession.persistentModelID
        session = LanguageModelSession()
    }

    // MARK: - Send Message

    func send(_ text: String, in chatSession: ChatSession) async {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        guard !isGenerating else { return }

        // Re-check availability each time before generating
        checkAvailability()
        guard isModelReady else {
            errorMessage = availabilityDescription
            return
        }

        errorMessage = nil

        let userMessage = ChatMessage(role: .user, content: text)
        chatSession.messages.append(userMessage)

        if chatSession.messages.filter({ $0.role == .user }).count == 1 {
            chatSession.title = String(text.prefix(40))
        }

        let assistantMessage = ChatMessage(role: .assistant, content: "", isStreaming: true)
        chatSession.messages.append(assistantMessage)

        isGenerating = true

        do {
            if session == nil {
                session = LanguageModelSession()
            }

            let stream = session!.streamResponse(to: text)
            var accumulated = ""

            for try await partial in stream {
                accumulated = String(describing: partial)
                assistantMessage.content = accumulated
            }

            assistantMessage.isStreaming = false
        } catch let genError as LanguageModelSession.GenerationError {
            let description = describeGenerationError(genError)
            assistantMessage.content = description
            assistantMessage.isStreaming = false
            errorMessage = description
        } catch {
            assistantMessage.content = "Error: \(error.localizedDescription)"
            assistantMessage.isStreaming = false
            errorMessage = error.localizedDescription
        }

        isGenerating = false
        try? modelContext.save()
    }

    // MARK: - Helpers

    private func describeGenerationError(_ error: LanguageModelSession.GenerationError) -> String {
        switch error {
        case .guardrailViolation:
            return "The request was blocked by content guardrails."
        case .exceededContextWindowSize:
            return "The conversation is too long. Please start a new chat."
        case .decodingFailure:
            return "The model failed to decode a response. Please try again."
        default:
            // Fallback for any cases that aren't explicitly handled in this project's SDK version
            return "Generation failed (code \(error._code)). Please try again."
        }
    }

    func deleteSession(_ chatSession: ChatSession) {
        if currentSessionID == chatSession.persistentModelID {
            currentSessionID = nil
            session = nil
        }
        modelContext.delete(chatSession)
        try? modelContext.save()
    }
}


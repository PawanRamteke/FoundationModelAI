import SwiftUI
import SwiftData

struct ChatView: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var chatSession: ChatSession
    @State var viewModel: ChatViewModel
    @State private var inputText = ""
    @State private var scrollProxy: ScrollViewProxy?

    var body: some View {
        VStack(spacing: 0) {
            messageList
            Divider()
            ChatInputBar(
                text: $inputText,
                isGenerating: viewModel.isGenerating,
                onSend: sendMessage
            )
        }
        .navigationTitle(chatSession.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                modelBadge
            }
        }
        .safeAreaInset(edge: .top, spacing: 0) {
            if !viewModel.isModelReady {
                Label(viewModel.availabilityDescription, systemImage: "exclamationmark.triangle.fill")
                    .font(.footnote)
                    .foregroundStyle(.orange)
                    .padding(10)
                    .frame(maxWidth: .infinity)
                    .background(.orange.opacity(0.12))
            }
        }
        .alert("Error", isPresented: .constant(viewModel.errorMessage != nil && viewModel.isModelReady)) {
            Button("OK") { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var messageList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(chatSession.sortedMessages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }

                    Color.clear
                        .frame(height: 8)
                        .id("bottom")
                }
                .padding(.top, 8)
            }
            .onAppear {
                scrollProxy = proxy
                scrollToBottom(animated: false)
            }
            .onChange(of: chatSession.messages.count) {
                scrollToBottom(animated: true)
            }
            .onChange(of: chatSession.sortedMessages.last?.content) {
                scrollToBottom(animated: false)
            }
        }
    }

    private var modelBadge: some View {
        Label("On-Device", systemImage: "cpu")
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.ultraThinMaterial, in: Capsule())
    }

    private func sendMessage() {
        let text = inputText
        inputText = ""
        Task {
            await viewModel.send(text, in: chatSession)
        }
    }

    private func scrollToBottom(animated: Bool) {
        if animated {
            withAnimation(.easeOut(duration: 0.25)) {
                scrollProxy?.scrollTo("bottom", anchor: .bottom)
            }
        } else {
            scrollProxy?.scrollTo("bottom", anchor: .bottom)
        }
    }
}

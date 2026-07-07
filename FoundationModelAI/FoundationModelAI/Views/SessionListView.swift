import SwiftUI
import SwiftData

struct SessionListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ChatSession.createdAt, order: .reverse) private var sessions: [ChatSession]
    @State private var viewModel: ChatViewModel?
    @State private var selectedSession: ChatSession?

    var body: some View {
        NavigationSplitView {
            Group {
                if sessions.isEmpty {
                    emptyState
                } else {
                    List(sessions, selection: $selectedSession) { session in
                        NavigationLink(value: session) {
                            SessionRow(session: session)
                        }
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                viewModel?.deleteSession(session)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Chats")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: createNewSession) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 17, weight: .semibold))
                    }
                }
            }
        } detail: {
            if let session = selectedSession, let vm = viewModel {
                ChatView(chatSession: session, viewModel: vm)
            } else {
                welcomeDetail
            }
        }
        .onAppear {
            if viewModel == nil {
                viewModel = ChatViewModel(modelContext: modelContext)
            }
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Chats", systemImage: "bubble.left.and.bubble.right")
        } description: {
            Text("Tap the compose button to start a new conversation.")
        } actions: {
            Button("New Chat", action: createNewSession)
                .buttonStyle(.borderedProminent)
        }
    }

    private var welcomeDetail: some View {
        VStack(spacing: 16) {
            Image(systemName: "sparkles")
                .font(.system(size: 56))
                .foregroundStyle(.indigo.gradient)

            Text("Foundation Model AI")
                .font(.title2.bold())

            Text("Powered by Apple's on-device language model.\nYour conversations stay private on your device.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            if let vm = viewModel, !vm.isModelReady {
                modelUnavailableBanner(vm.availabilityDescription)
            }

            Button("Start a Chat", action: createNewSession)
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
                .padding(.top, 8)
        }
        .padding(32)
    }

    private func modelUnavailableBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.triangle.fill")
            .font(.footnote)
            .foregroundStyle(.orange)
            .multilineTextAlignment(.center)
            .padding(12)
            .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private func createNewSession() {
        guard let vm = viewModel else { return }
        let session = vm.startNewSession()
        selectedSession = session
    }
}

struct SessionRow: View {
    let session: ChatSession

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(session.title)
                .font(.headline)
                .lineLimit(1)

            if let last = session.lastMessage {
                Text(last.content.isEmpty ? "…" : last.content)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            } else {
                Text("No messages yet")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 2)
    }
}

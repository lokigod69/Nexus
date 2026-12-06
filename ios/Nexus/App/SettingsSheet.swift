import SwiftUI

struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var skin: NexusSkin
    let onSaved: () -> Void

    @State private var baseURL: String = NexusSharedStore.shared.baseURL
    @State private var token: String = NexusSharedStore.shared.token
    @State private var statusText: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Nexus Server (Shared with iOS Share Extension)") {
                    TextField("https://www.mynexus.lol", text: $baseURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    SecureField("NEXUS_PASSWORD token", text: $token)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }

                Section("Visual Skin") {
                    ForEach(NexusSkin.allCases) { option in
                        Button {
                            skin = option
                            NexusSharedStore.shared.skin = option
                        } label: {
                            HStack(spacing: 12) {
                                Circle()
                                    .fill(option.swatchColor)
                                    .frame(width: 16, height: 16)
                                    .overlay(Circle().stroke(Color.primary.opacity(0.2), lineWidth: 1))
                                Text(option.displayName)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if skin == option {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(skin.accent)
                                }
                            }
                        }
                    }
                }

                Section("Offline Queue") {
                    let queued = NexusSharedStore.shared.offlineQueue.count
                    HStack {
                        Text("Waiting to sync")
                        Spacer()
                        Text("\(queued)")
                            .font(.system(.body, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                }

                if let statusText {
                    Section {
                        Text(statusText).font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .navigationTitle("Nexus Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        NexusSharedStore.shared.baseURL = baseURL
                        NexusSharedStore.shared.token = token
                        statusText = "Saved to App Group — Share Extension ready."
                        onSaved()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

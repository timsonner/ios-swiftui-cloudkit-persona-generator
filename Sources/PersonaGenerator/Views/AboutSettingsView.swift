#if canImport(SwiftUI)
import PersonaCore
import SwiftUI

struct AboutSettingsView: View {
    @Bindable var library: PersonaLibrary
    @Environment(\.dismiss) private var dismiss
    @AppStorage("personaDefaultSort") private var defaultSortRaw = PersonaSortOrder.recentlyModified.rawValue

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        Image("BrandMark", bundle: .module)
                            .resizable()
                            .scaledToFit()
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Persona Studio")
                                .font(.title2.bold())
                            Text("Version \(appVersion) (\(appBuild))")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                }

                Section("Sync") {
                    LabeledContent("Status", value: syncLabel)
                    Button("Sync Now") {
                        Task { await library.syncIfPossible() }
                    }
                }

                Section("Defaults") {
                    Picker("Sort", selection: $defaultSortRaw) {
                        Text("Recently Modified").tag(PersonaSortOrder.recentlyModified.rawValue)
                        Text("Title A to Z").tag(PersonaSortOrder.titleAscending.rawValue)
                        Text("Name A to Z").tag(PersonaSortOrder.nameAscending.rawValue)
                    }
                    .onChange(of: defaultSortRaw) { _, newValue in
                        if let order = PersonaSortOrder(rawValue: newValue) {
                            library.query.sortOrder = order
                        }
                    }
                }

                Section("Privacy") {
                    Text("Your personas are stored on this device and, when you are signed in to iCloud, in your private iCloud database. No analytics, no tracking, no third-party accounts. Random portrait downloads contact thispersondoesnotexist.com only when you tap that button.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section {
                    Text("Designed and built by Timothy Sonner.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("About")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }

    private var syncLabel: String {
        switch library.syncStatus {
        case .synced:
            return "Synced"
        case .syncing:
            return "Syncing"
        case .offline:
            return "Offline"
        case .iCloudUnavailable:
            return "iCloud unavailable"
        }
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0"
    }

    private var appBuild: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }
}
#endif
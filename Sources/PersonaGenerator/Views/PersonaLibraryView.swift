#if canImport(SwiftUI)
import PersonaCore
import SwiftUI

struct PersonaLibraryView: View {
    @Bindable var library: PersonaLibrary
    @State private var showingDeleteConfirmID: UUID?
    @State private var sharePersona: Persona?
    @AppStorage("personaDefaultSort") private var defaultSortRaw = PersonaSortOrder.recentlyModified.rawValue

    var body: some View {
        NavigationStack {
            Group {
                switch library.phase {
                case .loading:
                    ProgressView("Loading personas")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                case .error(let message):
                    ContentUnavailableView {
                        Label("Could Not Load", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Retry") {
                            Task { await library.bootstrap() }
                        }
                    }
                case .empty:
                    ContentUnavailableView {
                        Label("No Personas Yet", systemImage: "person.crop.circle.badge.plus")
                    } description: {
                        Text("Create a persona to organize profiles, contacts, and gallery images.")
                    } actions: {
                        Button("Add Persona") {
                            presentEditor(for: nil)
                        }
                    }
                case .ready:
                    listContent
                }
            }
            .navigationTitle("Personas")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    BrandNavTile()
                }
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        presentEditor(for: nil)
                    } label: {
                        Label("Add Persona", systemImage: "plus")
                    }
                    Button {
                        library.showingAbout = true
                    } label: {
                        Label("About", systemImage: "gearshape")
                    }
                }
            }
            .safeAreaInset(edge: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 8) {
                    syncLine
                    if library.syncStatus == .offline, let error = library.lastSyncError {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Picker("Filter", selection: $library.query.filter) {
                        Text("All").tag(PersonaListFilter.all)
                        Text("Favorites").tag(PersonaListFilter.favorites)
                    }
                    .pickerStyle(.segmented)
                }
                .padding(.horizontal)
                .padding(.bottom, 4)
                .background(.bar)
            }
            .searchable(text: $library.query.searchText, prompt: "Search personas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Sort", selection: $library.query.sortOrder) {
                            Text("Recently Modified").tag(PersonaSortOrder.recentlyModified)
                            Text("Title A to Z").tag(PersonaSortOrder.titleAscending)
                            Text("Name A to Z").tag(PersonaSortOrder.nameAscending)
                        }
                    } label: {
                        Label("Sort", systemImage: "arrow.up.arrow.down")
                    }
                }
            }
            .refreshable {
                await library.syncIfPossible()
            }
            .sheet(isPresented: $library.showingAbout) {
                AboutSettingsView(library: library)
            }
            .sheet(isPresented: $library.isPresentingEditor) {
                PersonaEditorView(
                    library: library,
                    editingID: library.editorPersonaID
                )
            }
            .confirmationDialog(
                "Delete persona?",
                isPresented: Binding(
                    get: { showingDeleteConfirmID != nil },
                    set: { if !$0 { showingDeleteConfirmID = nil } }
                ),
                titleVisibility: .visible
            ) {
                if let id = showingDeleteConfirmID {
                    Button("Delete", role: .destructive) {
                        Task { await library.deletePersona(id: id) }
                    }
                }
            }
            .sheet(item: $sharePersona) { persona in
                let formatter = DateFormatter()
                formatter.dateStyle = .medium
                let text = PersonaExport.plainTextSummary(for: persona, dateFormatter: formatter)
                ActivityShareSheet(items: [text])
            }
        }
        .task {
            if let raw = PersonaSortOrder(rawValue: defaultSortRaw) {
                library.query.sortOrder = raw
            }
            await library.bootstrap()
        }
        .onChange(of: library.query.sortOrder) { _, newValue in
            defaultSortRaw = newValue.rawValue
        }
    }

    @ViewBuilder
    private var listContent: some View {
        if library.visiblePersonas.isEmpty {
            if library.query.filter == .favorites {
                ContentUnavailableView {
                    Label("No Favorites", systemImage: "star")
                } description: {
                    Text("Favorite personas from the library to see them here.")
                }
            } else if library.query.searchText.isEmpty {
                ContentUnavailableView {
                    Label("No Personas", systemImage: "person.crop.circle")
                }
            } else {
                ContentUnavailableView.search(text: library.query.searchText)
            }
        } else {
            List(library.visiblePersonas) { persona in
                NavigationLink(value: persona.id) {
                    PersonaRowView(persona: persona) {
                        Task { await library.toggleFavorite(id: persona.id) }
                    }
                }
                .accessibilityLabel("\(persona.title), \(persona.name)")
                .swipeActions(edge: .leading) {
                    Button {
                        Task { await library.toggleFavorite(id: persona.id) }
                    } label: {
                        Label("Favorite", systemImage: persona.isFavorite ? "star.slash" : "star")
                    }
                    .tint(BrandChrome.gold)
                }
                .swipeActions(edge: .trailing) {
                    Button {
                        sharePersona = persona
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        showingDeleteConfirmID = persona.id
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
                .contextMenu {
                    Button {
                        Task { await library.toggleFavorite(id: persona.id) }
                    } label: {
                        Label(persona.isFavorite ? "Unfavorite" : "Favorite", systemImage: "star")
                    }
                    Button {
                        sharePersona = persona
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    Button(role: .destructive) {
                        showingDeleteConfirmID = persona.id
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationDestination(for: UUID.self) { id in
                if let persona = library.persona(id: id) {
                    PersonaDetailView(library: library, personaID: id, initialPersona: persona)
                }
            }
        }
    }

    @ViewBuilder
    private var syncLine: some View {
        let text: String
        switch library.syncStatus {
        case .synced:
            text = "Synced"
        case .syncing:
            text = "Syncing"
        case .offline:
            text = "Offline"
        case .iCloudUnavailable:
            text = "iCloud unavailable"
        }
        Text(text)
            .font(.footnote.weight(.medium))
            .foregroundStyle(.secondary)
    }

    private func presentEditor(for id: UUID?) {
        library.editorPersonaID = id
        library.isPresentingEditor = true
    }
}

struct PersonaRowView: View {
    var persona: Persona
    var onFavoriteToggle: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            PersonaUIImageView(personaImage: persona.profileImage, monogramSeed: persona.title)
                .frame(width: 48, height: 48)
                .clipShape(Circle())
                .accessibilityLabel("Avatar for \(persona.title)")
            VStack(alignment: .leading, spacing: 4) {
                Text(persona.title)
                    .font(.headline)
                if !persona.name.isEmpty {
                    Text(persona.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if !persona.headline.isEmpty {
                    Text(persona.headline)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer(minLength: 8)
            Button {
                onFavoriteToggle()
            } label: {
                Image(systemName: persona.isFavorite ? "star.fill" : "star")
                    .foregroundStyle(persona.isFavorite ? BrandChrome.gold : Color.secondary)
            }
            .buttonStyle(.plain)
            .frame(minWidth: 44, minHeight: 44)
            .sensoryFeedback(.selection, trigger: persona.isFavorite)
            .accessibilityLabel(persona.isFavorite ? "Remove favorite" : "Mark favorite")
        }
        .padding(.vertical, 4)
    }
}

#if canImport(UIKit)
import UIKit

struct ActivityShareSheet: UIViewControllerRepresentable {
    var items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
#endif
#endif
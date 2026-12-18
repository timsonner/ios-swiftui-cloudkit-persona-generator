#if canImport(SwiftUI)
import Foundation
import Observation
import PersonaCore

enum PersonaLibraryPhase: Equatable {
    case loading
    case ready
    case empty
    case error(String)
}

enum PersonaSyncStatusLine: Equatable {
    case synced
    case syncing
    case offline
    case iCloudUnavailable
}

@Observable
@MainActor
final class PersonaLibrary {
    var personas: [Persona] = []
    var phase: PersonaLibraryPhase = .loading
    var syncStatus: PersonaSyncStatusLine = .offline
    var lastSyncError: String?
    var query = PersonaListQuery()
    var showingAbout = false
    var editorPersonaID: UUID?
    var isPresentingEditor = false

    private let repository: any PersonaRepository
    private var syncEngine: SyncEngine<CloudKitPersonaStore>?
    private let validator = PersonaValidator()

    init(repository: any PersonaRepository, cloudStore: CloudKitPersonaStore?) {
        self.repository = repository
        if let cloudStore {
            syncEngine = SyncEngine(remoteStore: cloudStore)
        }
    }

    var visiblePersonas: [Persona] {
        let active = personas.filter { $0.syncState != .pendingDelete }
        return PersonaFiltering.apply(query, to: active)
    }

    func bootstrap() async {
        phase = .loading
        do {
            personas = try await repository.loadAll()
            phase = personas.filter({ $0.syncState != .pendingDelete }).isEmpty ? .empty : .ready
        } catch {
            phase = .error(error.localizedDescription)
        }
        await syncIfPossible()
    }

    func syncIfPossible() async {
        guard let syncEngine else {
            syncStatus = .offline
            return
        }
        syncStatus = .syncing
        lastSyncError = nil
        do {
            try await syncEngine.sync(repository: repository)
            personas = try await repository.loadAll()
            syncStatus = .synced
            let visible = personas.filter { $0.syncState != .pendingDelete }
            phase = visible.isEmpty ? .empty : .ready
        } catch let error as PersonaError {
            switch error {
            case .noICloudAccount, .iCloudRestricted:
                syncStatus = .iCloudUnavailable
            case .networkUnavailable:
                syncStatus = .offline
                lastSyncError = "Network unavailable."
            default:
                syncStatus = .offline
                lastSyncError = String(describing: error)
            }
            if let loaded = try? await repository.loadAll() {
                personas = loaded
                let visible = personas.filter { $0.syncState != .pendingDelete }
                phase = visible.isEmpty ? .empty : .ready
            }
        } catch {
            syncStatus = .offline
            lastSyncError = error.localizedDescription
        }
    }

    func validate(draft: PersonaEditorDraft) -> [PersonaValidationError] {
        let persona = draft.makeNewPersona()
        return validator.validate(persona)
    }

    func save(draft: PersonaEditorDraft, editingID: UUID?) async throws {
        if let editingID, let existing = personas.first(where: { $0.id == editingID }) {
            var updated = draft.apply(to: existing)
            let errors = validator.validate(updated)
            if !errors.isEmpty {
                throw PersonaError.validation(errors)
            }
            if let website = PersonaValidator.normalizedWebsite(updated.website) {
                updated.website = website
            }
            try await repository.save(updated)
        } else {
            var created = draft.makeNewPersona()
            let errors = validator.validate(created)
            if !errors.isEmpty {
                throw PersonaError.validation(errors)
            }
            if let website = PersonaValidator.normalizedWebsite(created.website) {
                created.website = website
            }
            try await repository.save(created)
        }
        personas = try await repository.loadAll()
        phase = personas.filter({ $0.syncState != .pendingDelete }).isEmpty ? .empty : .ready
        await syncIfPossible()
    }

    func toggleFavorite(id: UUID) async {
        guard let updated = try? await repository.toggleFavorite(id: id) else {
            return
        }
        if let index = personas.firstIndex(where: { $0.id == id }) {
            personas[index] = updated
        }
        await syncIfPossible()
    }

    func deletePersona(id: UUID) async {
        do {
            try await repository.stageDelete(id: id)
            personas = try await repository.loadAll()
            phase = personas.filter({ $0.syncState != .pendingDelete }).isEmpty ? .empty : .ready
            await syncIfPossible()
        } catch {
            lastSyncError = error.localizedDescription
        }
    }

    func persona(id: UUID) -> Persona? {
        personas.first { $0.id == id }
    }
}
#endif
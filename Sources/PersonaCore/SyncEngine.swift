import Foundation

public struct SyncEngine<Store: RemotePersonaStore>: Sendable {
    public var remoteStore: Store

    public init(remoteStore: Store) {
        self.remoteStore = remoteStore
    }

    public func sync(repository: any PersonaRepository) async throws {
        let status = try await remoteStore.accountStatus()
        switch status {
        case .available:
            break
        case .noAccount:
            throw PersonaError.noICloudAccount
        case .restricted:
            throw PersonaError.iCloudRestricted
        case .couldNotDetermine:
            throw PersonaError.sync("Could not determine iCloud account status.")
        }

        try await pullRemoteChanges(into: repository)
        try await pushLocalChanges(from: repository)
    }

    private func pullRemoteChanges(into repository: any PersonaRepository) async throws {
        var cursor: Data?
        repeat {
            let page = try await remoteStore.fetchChanges(cursor: cursor)
            try await mergeRemote(page.personas, into: repository)
            cursor = page.nextCursor
        } while cursor != nil
    }

    private func mergeRemote(_ remotePersonas: [Persona], into repository: any PersonaRepository) async throws {
        let localPersonas = try await repository.loadAll()
        let localByRecord = Dictionary(uniqueKeysWithValues: localPersonas.map { ($0.recordName, $0) })

        for var remote in remotePersonas {
            remote.syncState = .synced
            if let local = localByRecord[remote.recordName] {
                if local.syncState == .pendingDelete {
                    continue
                }
                let winner = resolvedConflict(local: local, remote: remote)
                try await repository.save(winner)
            } else if let local = localPersonas.first(where: { $0.id == remote.id }) {
                if local.syncState == .pendingDelete {
                    continue
                }
                let winner = resolvedConflict(local: local, remote: remote)
                try await repository.save(winner)
            } else {
                try await repository.save(remote)
            }
        }
    }

    private func resolvedConflict(local: Persona, remote: Persona) -> Persona {
        if local.modifiedAt >= remote.modifiedAt {
            return local
        }
        var merged = remote
        merged.id = local.id
        merged.recordName = local.recordName
        merged.createdAt = local.createdAt
        merged.syncState = .synced
        return merged
    }

    private func pushLocalChanges(from repository: any PersonaRepository) async throws {
        let uploads = try await repository.pendingUploads()
        for persona in uploads {
            do {
                let synced = try await remoteStore.upload(persona)
                var saved = synced
                saved.id = persona.id
                saved.recordName = persona.recordName
                saved.syncState = .synced
                try await repository.save(saved)
            } catch let error as PersonaError {
                throw error
            } catch {
                throw PersonaError.networkUnavailable
            }
        }

        let deletes = try await repository.pendingDeletes()
        for persona in deletes {
            do {
                try await remoteStore.delete(recordName: persona.recordName)
                try await repository.delete(id: persona.id)
            } catch let error as PersonaError {
                throw error
            } catch {
                throw PersonaError.networkUnavailable
            }
        }
    }
}
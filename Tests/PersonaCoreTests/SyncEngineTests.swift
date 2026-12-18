import Foundation
import PersonaCore
import Testing

private final class FakeRemoteStore: RemotePersonaStore, @unchecked Sendable {
    var account: RemoteAccountStatus
    var pages: [RemoteFetchPage]
    var uploaded: [Persona] = []
    var deleted: [String] = []
    var uploadError: PersonaError?
    var fetchError: PersonaError?

    init(
        account: RemoteAccountStatus,
        pages: [RemoteFetchPage],
        uploadError: PersonaError? = nil,
        fetchError: PersonaError? = nil
    ) {
        self.account = account
        self.pages = pages
        self.uploadError = uploadError
        self.fetchError = fetchError
    }

    func accountStatus() async throws -> RemoteAccountStatus {
        account
    }

    func fetchChanges(cursor: Data?) async throws -> RemoteFetchPage {
        if let fetchError {
            throw fetchError
        }
        if cursor == nil {
            return pages[0]
        }
        guard let index = cursor.flatMap({ Int(String(data: $0, encoding: .utf8) ?? "") }) else {
            return RemoteFetchPage(personas: [], nextCursor: nil)
        }
        let next = index + 1
        if next < pages.count {
            return pages[next]
        }
        return RemoteFetchPage(personas: [], nextCursor: nil)
    }

    func upload(_ persona: Persona) async throws -> Persona {
        if let uploadError {
            throw uploadError
        }
        uploaded.append(persona)
        var synced = persona
        synced.syncState = .synced
        return synced
    }

    func delete(recordName: String) async throws {
        deleted.append(recordName)
    }
}

@Test func syncEngineFollowsCursorsAndMerges() async throws {
    let remoteA = Persona(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000001") ?? UUID(),
        recordName: "r1",
        title: "Remote One",
        modifiedAt: Date(timeIntervalSince1970: 100),
        syncState: .synced
    )
    let remoteB = Persona(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000002") ?? UUID(),
        recordName: "r2",
        title: "Remote Two",
        modifiedAt: Date(timeIntervalSince1970: 200),
        syncState: .synced
    )
    let remoteC = Persona(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000003") ?? UUID(),
        recordName: "r3",
        title: "Remote Three",
        modifiedAt: Date(timeIntervalSince1970: 300),
        syncState: .synced
    )

    let store = FakeRemoteStore(
        account: .available,
        pages: [
            RemoteFetchPage(personas: [remoteA], nextCursor: Data("0".utf8)),
            RemoteFetchPage(personas: [remoteB], nextCursor: Data("1".utf8)),
            RemoteFetchPage(personas: [remoteC], nextCursor: nil),
        ]
    )

    let repository = InMemoryPersonaRepository()
    let engine = SyncEngine(remoteStore: store)
    try await engine.sync(repository: repository)

    let all = try await repository.loadAll()
    #expect(all.count == 3)
}

@Test func syncEnginePushesPendingUploadsAndDeletes() async throws {
    let local = Persona(recordName: "local", title: "Local", syncState: .pendingUpload)
    let pendingDelete = Persona(recordName: "gone", title: "Gone", syncState: .pendingDelete)
    let repository = InMemoryPersonaRepository(personas: [local, pendingDelete])

    let store = FakeRemoteStore(
        account: .available,
        pages: [RemoteFetchPage(personas: [], nextCursor: nil)]
    )
    let engine = SyncEngine(remoteStore: store)
    try await engine.sync(repository: repository)

    #expect(store.uploaded.count == 1)
    #expect(store.deleted.contains("gone"))
}

@Test func syncEngineResolvesConflictByNewestModifiedAt() async throws {
    let id = UUID(uuidString: "00000000-0000-0000-0000-000000000099") ?? UUID()
    let local = Persona(
        id: id,
        recordName: "conflict",
        title: "Local",
        modifiedAt: Date(timeIntervalSince1970: 50),
        syncState: .synced
    )
    let remote = Persona(
        id: id,
        recordName: "conflict",
        title: "Remote",
        modifiedAt: Date(timeIntervalSince1970: 500),
        syncState: .synced
    )

    let repository = InMemoryPersonaRepository(personas: [local])
    let store = FakeRemoteStore(
        account: .available,
        pages: [RemoteFetchPage(personas: [remote], nextCursor: nil)]
    )
    let engine = SyncEngine(remoteStore: store)
    try await engine.sync(repository: repository)

    let all = try await repository.loadAll()
    #expect(all.first?.title == "Remote")
}

@Test func syncEngineSurfacesAccountAndNetworkErrors() async throws {
    let repository = InMemoryPersonaRepository()
    let noAccount = SyncEngine(remoteStore: FakeRemoteStore(account: .noAccount, pages: []))
    await #expect(throws: PersonaError.noICloudAccount) {
        try await noAccount.sync(repository: repository)
    }

    let local = Persona(title: "Local", syncState: .pendingUpload)
    let repo = InMemoryPersonaRepository(personas: [local])
    let network = SyncEngine(
        remoteStore: FakeRemoteStore(
            account: .available,
            pages: [RemoteFetchPage(personas: [], nextCursor: nil)],
            uploadError: .networkUnavailable
        )
    )
    await #expect(throws: PersonaError.networkUnavailable) {
        try await network.sync(repository: repo)
    }
    let remaining = try await repo.loadAll()
    #expect(remaining.count == 1)
}
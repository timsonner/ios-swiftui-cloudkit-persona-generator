import Foundation

public enum RemoteAccountStatus: Sendable, Equatable {
    case available
    case noAccount
    case restricted
    case couldNotDetermine
}

public struct RemoteFetchPage: Sendable {
    public var personas: [Persona]
    public var nextCursor: Data?

    public init(personas: [Persona], nextCursor: Data?) {
        self.personas = personas
        self.nextCursor = nextCursor
    }
}

public protocol RemotePersonaStore: Sendable {
    func accountStatus() async throws -> RemoteAccountStatus
    func fetchChanges(cursor: Data?) async throws -> RemoteFetchPage
    func upload(_ persona: Persona) async throws -> Persona
    func delete(recordName: String) async throws
}
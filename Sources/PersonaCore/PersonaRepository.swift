import Foundation

public protocol PersonaRepository: Sendable {
    func loadAll() async throws -> [Persona]
    func save(_ persona: Persona) async throws
    func delete(id: UUID) async throws
    func stageDelete(id: UUID) async throws
    func toggleFavorite(id: UUID) async throws -> Persona
    func pendingUploads() async throws -> [Persona]
    func pendingDeletes() async throws -> [Persona]
}

public actor InMemoryPersonaRepository: PersonaRepository {
    private var personas: [UUID: Persona] = [:]

    public init(personas: [Persona] = []) {
        for persona in personas {
            self.personas[persona.id] = persona
        }
    }

    public func loadAll() async throws -> [Persona] {
        Array(personas.values)
    }

    public func save(_ persona: Persona) async throws {
        personas[persona.id] = persona
    }

    public func delete(id: UUID) async throws {
        guard personas[id] != nil else {
            throw PersonaError.notFound(id)
        }
        personas[id] = nil
    }

    public func stageDelete(id: UUID) async throws {
        guard var persona = personas[id] else {
            throw PersonaError.notFound(id)
        }
        persona.syncState = .pendingDelete
        persona.modifiedAt = Date()
        personas[id] = persona
    }

    public func toggleFavorite(id: UUID) async throws -> Persona {
        guard var persona = personas[id] else {
            throw PersonaError.notFound(id)
        }
        persona.isFavorite.toggle()
        persona.modifiedAt = Date()
        if persona.syncState == .synced {
            persona.syncState = .pendingUpload
        }
        personas[id] = persona
        return persona
    }

    public func pendingUploads() async throws -> [Persona] {
        personas.values.filter { $0.syncState == .pendingUpload }
    }

    public func pendingDeletes() async throws -> [Persona] {
        personas.values.filter { $0.syncState == .pendingDelete }
    }
}

public struct FilePersonaRepository: PersonaRepository, Sendable {
    private struct IndexFile: Codable {
        var personas: [PersonaIndexEntry]
    }

    private struct PersonaIndexEntry: Codable {
        var persona: PersonaMetadata
        var profileFileName: String?
        var galleryFileNames: [String]
    }

    private struct PersonaMetadata: Codable {
        var id: UUID
        var recordName: String
        var title: String
        var name: String
        var headline: String
        var bio: String
        var birthdate: Date?
        var email: String
        var phone: String
        var website: String
        var isFavorite: Bool
        var createdAt: Date
        var modifiedAt: Date
        var syncState: PersonaSyncState
        var galleryImageCount: Int
        var profileWidth: Int?
        var profileHeight: Int?
    }

    private let rootURL: URL
    private let fileManager: FileManager
    private let indexURL: URL
    private let imagesURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    public init(rootURL: URL, fileManager: FileManager = .default) throws {
        self.rootURL = rootURL
        self.fileManager = fileManager
        self.indexURL = rootURL.appendingPathComponent("personas.json")
        self.imagesURL = rootURL.appendingPathComponent("images", isDirectory: true)
        try fileManager.createDirectory(at: imagesURL, withIntermediateDirectories: true)
    }

    public func loadAll() async throws -> [Persona] {
        let index = try readIndex()
        return try index.personas.map { try loadPersona(from: $0) }
    }

    public func save(_ persona: Persona) async throws {
        var index = (try? readIndex()) ?? IndexFile(personas: [])
        let oldEntry = index.personas.first(where: { $0.persona.id == persona.id })
        index.personas.removeAll { $0.persona.id == persona.id }

        let profileFileName = try writeImage(persona.profileImage, prefix: persona.id.uuidString + "-profile")
        var galleryNames: [String] = []
        for (offset, image) in persona.galleryImages.enumerated() {
            let name = try writeImage(image, prefix: "\(persona.id.uuidString)-gallery-\(offset)")
            if let name {
                galleryNames.append(name)
            }
        }

        if let oldEntry {
            try removeImageFiles(from: oldEntry)
        }

        let metadata = PersonaMetadata(
            id: persona.id,
            recordName: persona.recordName,
            title: persona.title,
            name: persona.name,
            headline: persona.headline,
            bio: persona.bio,
            birthdate: persona.birthdate,
            email: persona.email,
            phone: persona.phone,
            website: persona.website,
            isFavorite: persona.isFavorite,
            createdAt: persona.createdAt,
            modifiedAt: persona.modifiedAt,
            syncState: persona.syncState,
            galleryImageCount: persona.galleryImages.count,
            profileWidth: persona.profileImage?.width,
            profileHeight: persona.profileImage?.height
        )

        index.personas.append(
            PersonaIndexEntry(persona: metadata, profileFileName: profileFileName, galleryFileNames: galleryNames)
        )
        try writeIndex(index)
    }

    public func delete(id: UUID) async throws {
        var index = try readIndex()
        guard let offset = index.personas.firstIndex(where: { $0.persona.id == id }) else {
            throw PersonaError.notFound(id)
        }
        let entry = index.personas.remove(at: offset)
        try removeImageFiles(from: entry)
        try writeIndex(index)
    }

    public func stageDelete(id: UUID) async throws {
        var index = try readIndex()
        guard let offset = index.personas.firstIndex(where: { $0.persona.id == id }) else {
            throw PersonaError.notFound(id)
        }
        index.personas[offset].persona.syncState = .pendingDelete
        index.personas[offset].persona.modifiedAt = Date()
        try writeIndex(index)
    }

    public func toggleFavorite(id: UUID) async throws -> Persona {
        var index = try readIndex()
        guard let offset = index.personas.firstIndex(where: { $0.persona.id == id }) else {
            throw PersonaError.notFound(id)
        }
        var metadata = index.personas[offset].persona
        metadata.isFavorite.toggle()
        metadata.modifiedAt = Date()
        if metadata.syncState == .synced {
            metadata.syncState = .pendingUpload
        }
        index.personas[offset].persona = metadata
        try writeIndex(index)
        return try loadPersona(from: index.personas[offset])
    }

    public func pendingUploads() async throws -> [Persona] {
        try await loadAll().filter { $0.syncState == .pendingUpload }
    }

    public func pendingDeletes() async throws -> [Persona] {
        try await loadAll().filter { $0.syncState == .pendingDelete }
    }

    private func readIndex() throws -> IndexFile {
        guard fileManager.fileExists(atPath: indexURL.path) else {
            return IndexFile(personas: [])
        }
        let data = try Data(contentsOf: indexURL)
        return try decoder.decode(IndexFile.self, from: data)
    }

    private func writeIndex(_ index: IndexFile) throws {
        let data = try encoder.encode(index)
        try data.write(to: indexURL, options: .atomic)
    }

    private func loadPersona(from entry: PersonaIndexEntry) throws -> Persona {
        let profile = try loadImage(named: entry.profileFileName)
        var gallery: [PersonaImage] = []
        for name in entry.galleryFileNames {
            if let image = try loadImage(named: name) {
                gallery.append(image)
            }
        }
        let meta = entry.persona
        return Persona(
            id: meta.id,
            recordName: meta.recordName,
            title: meta.title,
            name: meta.name,
            headline: meta.headline,
            bio: meta.bio,
            birthdate: meta.birthdate,
            email: meta.email,
            phone: meta.phone,
            website: meta.website,
            isFavorite: meta.isFavorite,
            profileImage: profile,
            galleryImages: gallery,
            createdAt: meta.createdAt,
            modifiedAt: meta.modifiedAt,
            syncState: meta.syncState
        )
    }

    private func writeImage(_ image: PersonaImage?, prefix: String) throws -> String? {
        guard let image else {
            return nil
        }
        let fileName = "\(prefix).img"
        let url = imagesURL.appendingPathComponent(fileName)
        let payload = StoredImagePayload(data: image.data, width: image.width, height: image.height)
        let data = try encoder.encode(payload)
        try data.write(to: url, options: .atomic)
        return fileName
    }

    private func loadImage(named fileName: String?) throws -> PersonaImage? {
        guard let fileName else {
            return nil
        }
        let url = imagesURL.appendingPathComponent(fileName)
        guard fileManager.fileExists(atPath: url.path) else {
            return nil
        }
        let data = try Data(contentsOf: url)
        let payload = try decoder.decode(StoredImagePayload.self, from: data)
        return PersonaImage(data: payload.data, width: payload.width, height: payload.height)
    }

    private func removeImageFiles(from entry: PersonaIndexEntry) throws {
        if let profile = entry.profileFileName {
            try? fileManager.removeItem(at: imagesURL.appendingPathComponent(profile))
        }
        for name in entry.galleryFileNames {
            try? fileManager.removeItem(at: imagesURL.appendingPathComponent(name))
        }
    }

    private struct StoredImagePayload: Codable {
        var data: Data
        var width: Int
        var height: Int
    }
}
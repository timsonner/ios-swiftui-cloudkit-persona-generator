import Foundation
import PersonaCore
import Testing

private func samplePersona(title: String, favorite: Bool = false) -> Persona {
    Persona(title: title, name: "Alex", isFavorite: favorite, syncState: .synced)
}

@Test func inMemoryRepositoryCrud() async throws {
    let repository = InMemoryPersonaRepository()
    var persona = samplePersona(title: "Campaign")
    try await repository.save(persona)
    var all = try await repository.loadAll()
    #expect(all.count == 1)

    persona.title = "Updated"
    try await repository.save(persona)
    all = try await repository.loadAll()
    #expect(all.first?.title == "Updated")

    let toggled = try await repository.toggleFavorite(id: persona.id)
    #expect(toggled.isFavorite)

    try await repository.delete(id: persona.id)
    all = try await repository.loadAll()
    #expect(all.isEmpty)
}

@Test func fileRepositoryPersistsFavorites() async throws {
    let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    let repository = try FilePersonaRepository(rootURL: root)
    let persona = samplePersona(title: "Studio", favorite: true)
    try await repository.save(persona)

    let reloaded = try FilePersonaRepository(rootURL: root)
    let all = try await reloaded.loadAll()
    #expect(all.count == 1)
    #expect(all.first?.isFavorite == true)
}

@Test func deleteByIdDoesNotUseFilteredIndices() async throws {
    let repository = InMemoryPersonaRepository(personas: [
        samplePersona(title: "Alpha", favorite: false),
        samplePersona(title: "Beta", favorite: true),
    ])
    let all = try await repository.loadAll()
    let beta = all.first { $0.title == "Beta" }
    let betaID = try #require(beta?.id)

    let filtered = PersonaFiltering.apply(PersonaListQuery(filter: .favorites), to: all)
    #expect(filtered.count == 1)

    try await repository.delete(id: betaID)
    let remaining = try await repository.loadAll()
    #expect(remaining.count == 1)
    #expect(remaining.first?.title == "Alpha")
}
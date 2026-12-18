#if canImport(SwiftUI)
import PersonaCore
import SwiftUI

@main
struct PersonaGeneratorApp: App {
    @State private var library: PersonaLibrary

    init() {
        let repository: any PersonaRepository
        do {
            let support = try AppStorageLocations.applicationSupportDirectory()
            repository = try FilePersonaRepository(rootURL: support)
        } catch {
            repository = InMemoryPersonaRepository()
        }
        #if canImport(CloudKit)
        let cloud = CloudKitPersonaStore()
        #else
        let cloud: CloudKitPersonaStore? = nil
        #endif
        _library = State(initialValue: PersonaLibrary(repository: repository, cloudStore: cloud))
    }

    var body: some Scene {
        WindowGroup {
            PersonaLibraryView(library: library)
        }
    }
}

enum AppStorageLocations {
    static func applicationSupportDirectory() throws -> URL {
        let base = try FileManager.default.url(
            for: .applicationSupportDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folder = base.appendingPathComponent("PersonaGenerator", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
#endif
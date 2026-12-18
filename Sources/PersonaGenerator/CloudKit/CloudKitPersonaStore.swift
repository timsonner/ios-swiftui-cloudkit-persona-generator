import Foundation
import PersonaCore

#if canImport(CloudKit)
import CloudKit

struct CloudKitPersonaStore: RemotePersonaStore {
    private let container: CKContainer
    private let database: CKDatabase
    private let recordType = "Persona"
    private let tempStore = AssetTempFileStore()

    init(containerIdentifier: String = "iCloud.com.timsonner.PersonaGenerator") {
        container = CKContainer(identifier: containerIdentifier)
        database = container.privateCloudDatabase
    }

    func accountStatus() async throws -> RemoteAccountStatus {
        let status = try await container.accountStatus()
        switch status {
        case .available:
            return .available
        case .noAccount:
            return .noAccount
        case .restricted:
            return .restricted
        case .couldNotDetermine:
            return .couldNotDetermine
        case .temporarilyUnavailable:
            return .couldNotDetermine
        @unknown default:
            return .couldNotDetermine
        }
    }

    func fetchChanges(cursor: Data?) async throws -> RemoteFetchPage {
        var personas: [Persona] = []
        let query = CKQuery(recordType: recordType, predicate: NSPredicate(value: true))
        let match: (matchResults: [(CKRecord.ID, Result<CKRecord, Error>)], queryCursor: CKQueryOperation.Cursor?)
        if let cursor, let ckCursor = try? NSKeyedUnarchiver.unarchivedObject(
            ofClass: CKQueryOperation.Cursor.self,
            from: cursor
        ) {
            match = try await database.records(continuingMatchFrom: ckCursor, desiredKeys: nil, resultsLimit: 50)
        } else {
            match = try await database.records(matching: query, inZoneWith: nil, desiredKeys: nil, resultsLimit: 50)
        }

        for (_, result) in match.matchResults {
            if case let .success(record) = result, let persona = persona(from: record) {
                personas.append(persona)
            }
        }

        var next: Data?
        if let queryCursor = match.queryCursor {
            next = try? NSKeyedArchiver.archivedData(withRootObject: queryCursor, requiringSecureCoding: true)
        }
        return RemoteFetchPage(personas: personas, nextCursor: next)
    }

    func upload(_ persona: Persona) async throws -> Persona {
        let record = try await record(for: persona)
        let saved = try await database.save(record)
        guard let mapped = persona(from: saved) else {
            throw PersonaError.sync("Could not read saved persona.")
        }
        return mapped
    }

    func delete(recordName: String) async throws {
        let id = CKRecord.ID(recordName: recordName)
        _ = try await database.deleteRecord(withID: id)
    }

    private func record(for persona: Persona) async throws -> CKRecord {
        let id = CKRecord.ID(recordName: persona.recordName)
        let record: CKRecord
        do {
            record = try await database.record(for: id)
        } catch {
            record = CKRecord(recordType: recordType, recordID: id)
        }

        var assetURLs: [URL] = []
        defer {
            for url in assetURLs {
                try? FileManager.default.removeItem(at: url)
            }
        }

        record["title"] = persona.title as CKRecordValue
        record["name"] = persona.name as CKRecordValue
        record["headline"] = persona.headline as CKRecordValue
        record["bio"] = persona.bio as CKRecordValue
        if let birthdate = persona.birthdate {
            record["birthdate"] = birthdate as CKRecordValue
        }
        record["email"] = persona.email as CKRecordValue
        record["phone"] = persona.phone as CKRecordValue
        record["website"] = persona.website as CKRecordValue
        record["isFavorite"] = (persona.isFavorite ? 1 : 0) as CKRecordValue
        record["modifiedAt"] = persona.modifiedAt as CKRecordValue

        if let profile = persona.profileImage {
            let url = try tempStore.write(data: profile.data, fileExtension: "jpg")
            assetURLs.append(url)
            record["image"] = CKAsset(fileURL: url)
        }
        var galleryAssets: [CKAsset] = []
        for image in persona.galleryImages {
            let url = try tempStore.write(data: image.data, fileExtension: "jpg")
            assetURLs.append(url)
            galleryAssets.append(CKAsset(fileURL: url))
        }
        record["images"] = galleryAssets as CKRecordValue
        return record
    }

    private func persona(from record: CKRecord) -> Persona? {
        guard let title = record["title"] as? String else {
            return nil
        }
        let id = UUID(uuidString: record.recordID.recordName) ?? UUID()
        let modifiedAt = (record["modifiedAt"] as? Date) ?? record.modificationDate ?? Date()
        let favoriteValue = record["isFavorite"]
        let isFavorite: Bool
        if let intVal = favoriteValue as? Int {
            isFavorite = intVal != 0
        } else if let boolVal = favoriteValue as? Bool {
            isFavorite = boolVal
        } else {
            isFavorite = false
        }

        let profile = image(from: record["image"] as? CKAsset)
        var gallery: [PersonaImage] = []
        if let assets = record["images"] as? [CKAsset] {
            for asset in assets {
                if let image = image(from: asset) {
                    gallery.append(image)
                }
            }
        }

        return Persona(
            id: id,
            recordName: record.recordID.recordName,
            title: title,
            name: record["name"] as? String ?? "",
            headline: record["headline"] as? String ?? "",
            bio: record["bio"] as? String ?? "",
            birthdate: record["birthdate"] as? Date,
            email: record["email"] as? String ?? "",
            phone: record["phone"] as? String ?? "",
            website: record["website"] as? String ?? "",
            isFavorite: isFavorite,
            profileImage: profile,
            galleryImages: gallery,
            createdAt: record.creationDate ?? modifiedAt,
            modifiedAt: modifiedAt,
            syncState: .synced
        )
    }

    private func image(from asset: CKAsset?) -> PersonaImage? {
        guard let asset, let fileURL = asset.fileURL else {
            return nil
        }
        guard let data = try? Data(contentsOf: fileURL) else {
            return nil
        }
        return PersonaImage(data: data, width: 0, height: 0)
    }
}
#else
struct CloudKitPersonaStore: RemotePersonaStore {
    func accountStatus() async throws -> RemoteAccountStatus {
        .couldNotDetermine
    }

    func fetchChanges(cursor: Data?) async throws -> RemoteFetchPage {
        RemoteFetchPage(personas: [], nextCursor: nil)
    }

    func upload(_ persona: Persona) async throws -> Persona {
        persona
    }

    func delete(recordName: String) async throws {}
}
#endif
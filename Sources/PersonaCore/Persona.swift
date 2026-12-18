import Foundation

public enum PersonaSyncState: String, Codable, Equatable, Sendable {
    case synced
    case pendingUpload
    case pendingDelete
}

public struct Persona: Codable, Equatable, Sendable, Hashable, Identifiable {
    public var id: UUID
    public var recordName: String
    public var title: String
    public var name: String
    public var headline: String
    public var bio: String
    public var birthdate: Date?
    public var email: String
    public var phone: String
    public var website: String
    public var isFavorite: Bool
    public var profileImage: PersonaImage?
    public var galleryImages: [PersonaImage]
    public var createdAt: Date
    public var modifiedAt: Date
    public var syncState: PersonaSyncState

    public static let maxGalleryImages = 5

    public init(
        id: UUID = UUID(),
        recordName: String? = nil,
        title: String,
        name: String = "",
        headline: String = "",
        bio: String = "",
        birthdate: Date? = nil,
        email: String = "",
        phone: String = "",
        website: String = "",
        isFavorite: Bool = false,
        profileImage: PersonaImage? = nil,
        galleryImages: [PersonaImage] = [],
        createdAt: Date = Date(),
        modifiedAt: Date = Date(),
        syncState: PersonaSyncState = .pendingUpload
    ) {
        self.id = id
        self.recordName = recordName ?? id.uuidString
        self.title = title
        self.name = name
        self.headline = headline
        self.bio = bio
        self.birthdate = birthdate
        self.email = email
        self.phone = phone
        self.website = website
        self.isFavorite = isFavorite
        self.profileImage = profileImage
        self.galleryImages = galleryImages
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
        self.syncState = syncState
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
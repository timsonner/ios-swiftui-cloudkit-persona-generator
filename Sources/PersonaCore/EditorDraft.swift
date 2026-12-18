import Foundation

public struct PersonaEditorDraft: Equatable, Sendable {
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

    public init(
        title: String = "",
        name: String = "",
        headline: String = "",
        bio: String = "",
        birthdate: Date? = nil,
        email: String = "",
        phone: String = "",
        website: String = "",
        isFavorite: Bool = false,
        profileImage: PersonaImage? = nil,
        galleryImages: [PersonaImage] = []
    ) {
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
    }

    public static func from(persona: Persona) -> PersonaEditorDraft {
        PersonaEditorDraft(
            title: persona.title,
            name: persona.name,
            headline: persona.headline,
            bio: persona.bio,
            birthdate: persona.birthdate,
            email: persona.email,
            phone: persona.phone,
            website: persona.website,
            isFavorite: persona.isFavorite,
            profileImage: persona.profileImage,
            galleryImages: persona.galleryImages
        )
    }

    public func apply(to persona: Persona, now: Date = Date()) -> Persona {
        var updated = persona
        updated.title = title
        updated.name = name
        updated.headline = headline
        updated.bio = bio
        updated.birthdate = birthdate
        updated.email = email
        updated.phone = phone
        updated.website = website
        updated.isFavorite = isFavorite
        updated.profileImage = profileImage
        updated.galleryImages = galleryImages
        updated.modifiedAt = now
        if updated.syncState == .synced {
            updated.syncState = .pendingUpload
        }
        return updated
    }

    public func makeNewPersona(now: Date = Date()) -> Persona {
        Persona(
            title: title,
            name: name,
            headline: headline,
            bio: bio,
            birthdate: birthdate,
            email: email,
            phone: phone,
            website: website,
            isFavorite: isFavorite,
            profileImage: profileImage,
            galleryImages: galleryImages,
            createdAt: now,
            modifiedAt: now,
            syncState: .pendingUpload
        )
    }
}
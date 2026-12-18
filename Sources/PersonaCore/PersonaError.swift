import Foundation

public enum PersonaField: String, Codable, Sendable, Hashable {
    case title
    case name
    case headline
    case bio
    case birthdate
    case email
    case phone
    case website
    case galleryImages
}

public struct PersonaValidationError: Equatable, Sendable {
    public var field: PersonaField
    public var message: String

    public init(field: PersonaField, message: String) {
        self.field = field
        self.message = message
    }
}

public enum PersonaError: Error, Equatable, Sendable {
    case validation([PersonaValidationError])
    case notFound(UUID)
    case io(String)
    case noICloudAccount
    case iCloudRestricted
    case networkUnavailable
    case quotaExceeded
    case serverConflict
    case sync(String)
    case unknown(String)
}
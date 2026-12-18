import Foundation

public struct PersonaExportPersonaPayload: Codable, Equatable, Sendable {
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
    public var galleryImageCount: Int
    public var createdAt: Date
    public var modifiedAt: Date
}

public enum PersonaExport {
    public static func plainTextSummary(for persona: Persona, dateFormatter: DateFormatter) -> String {
        var lines: [String] = []
        appendField("Title", persona.title, to: &lines)
        appendField("Name", persona.name, to: &lines)
        appendField("Headline", persona.headline, to: &lines)
        appendField("Bio", persona.bio, to: &lines)
        if let birthdate = persona.birthdate {
            lines.append("Birthday: \(dateFormatter.string(from: birthdate))")
        }
        appendField("Email", persona.email, to: &lines)
        if let website = PersonaValidator.normalizedWebsite(persona.website) {
            lines.append("Website: \(website)")
        } else {
            appendField("Website", persona.website, to: &lines)
        }
        appendField("Phone", persona.phone, to: &lines)
        if persona.isFavorite {
            lines.append("Favorite: yes")
        }
        if !persona.galleryImages.isEmpty {
            lines.append("Gallery images: \(persona.galleryImages.count)")
        }
        return lines.joined(separator: "\n")
    }

    public static func jsonData(for persona: Persona) throws -> Data {
        try JSONEncoder().encode(exportPayload(for: persona))
    }

    public static func jsonData(for personas: [Persona]) throws -> Data {
        try JSONEncoder().encode(personas.map(exportPayload(for:)))
    }

    public static func safeFileName(from title: String) -> String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let base = trimmed.isEmpty ? "Persona" : trimmed
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: " -_"))
        let scalars = base.unicodeScalars.map { allowed.contains($0) ? Character($0) : "-" }
        let collapsed = String(scalars)
            .replacingOccurrences(of: "  ", with: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let limited = String(collapsed.prefix(80))
        return limited.isEmpty ? "Persona" : limited
    }

    private static func exportPayload(for persona: Persona) -> PersonaExportPersonaPayload {
        PersonaExportPersonaPayload(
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
            galleryImageCount: persona.galleryImages.count,
            createdAt: persona.createdAt,
            modifiedAt: persona.modifiedAt
        )
    }

    private static func appendField(_ label: String, _ value: String, to lines: inout [String]) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            lines.append("\(label): \(trimmed)")
        }
    }
}
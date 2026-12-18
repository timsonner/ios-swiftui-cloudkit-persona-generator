import Foundation

public struct PersonaValidator {
    public var referenceDate: Date

    public init(referenceDate: Date = Date()) {
        self.referenceDate = referenceDate
    }

    public func validate(_ persona: Persona) -> [PersonaValidationError] {
        var errors: [PersonaValidationError] = []
        let trimmedTitle = persona.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedTitle.isEmpty {
            errors.append(PersonaValidationError(field: .title, message: "Title is required."))
        } else if trimmedTitle.count > 60 {
            errors.append(PersonaValidationError(field: .title, message: "Title must be at most 60 characters."))
        }

        if persona.name.count > 80 {
            errors.append(PersonaValidationError(field: .name, message: "Name must be at most 80 characters."))
        }
        if persona.headline.count > 120 {
            errors.append(PersonaValidationError(field: .headline, message: "Headline must be at most 120 characters."))
        }
        if persona.bio.count > 2000 {
            errors.append(PersonaValidationError(field: .bio, message: "Bio must be at most 2000 characters."))
        }

        if let birthdate = persona.birthdate, birthdate > referenceDate {
            errors.append(PersonaValidationError(field: .birthdate, message: "Birthday cannot be in the future."))
        }

        if !persona.email.isEmpty && !Self.isValidEmail(persona.email) {
            errors.append(PersonaValidationError(field: .email, message: "Enter a valid email address."))
        }

        if !persona.phone.isEmpty && !Self.isValidPhone(persona.phone) {
            errors.append(PersonaValidationError(field: .phone, message: "Enter a valid phone number."))
        }

        if !persona.website.isEmpty {
            if Self.normalizedWebsite(persona.website) == nil {
                errors.append(PersonaValidationError(field: .website, message: "Enter a valid website URL."))
            }
        }

        if persona.galleryImages.count > Persona.maxGalleryImages {
            errors.append(
                PersonaValidationError(
                    field: .galleryImages,
                    message: "At most \(Persona.maxGalleryImages) gallery images are allowed."
                )
            )
        }

        return errors
    }

    public static func isValidEmail(_ email: String) -> Bool {
        if email.contains(where: \.isWhitespace) {
            return false
        }
        let parts = email.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else {
            return false
        }
        let domain = String(parts[1])
        guard let dot = domain.lastIndex(of: "."), dot > domain.startIndex else {
            return false
        }
        let afterDot = domain[domain.index(after: dot)...]
        return !afterDot.isEmpty
    }

    public static func isValidPhone(_ phone: String) -> Bool {
        let allowed = CharacterSet(charactersIn: "+-() ")
        let filtered = phone.unicodeScalars.filter { CharacterSet.decimalDigits.contains($0) || allowed.contains($0) }
        guard filtered.count == phone.unicodeScalars.count else {
            return false
        }
        let digitCount = phone.filter(\.isNumber).count
        return digitCount >= 5 && digitCount <= 20 && phone.count >= 5 && phone.count <= 20
    }

    public static func normalizedWebsite(_ website: String) -> String? {
        let trimmed = website.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        var candidate = trimmed
        if !candidate.lowercased().hasPrefix("http://") && !candidate.lowercased().hasPrefix("https://") {
            candidate = "https://\(candidate)"
        }
        guard let url = URL(string: candidate), let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https",
              url.host != nil
        else {
            return nil
        }
        return candidate
    }
}
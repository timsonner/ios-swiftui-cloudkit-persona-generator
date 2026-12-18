import Foundation
import PersonaCore
import Testing

@Test func validationRequiresTitle() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
    let errors = validator.validate(Persona(title: "   "))
    #expect(errors.contains { $0.field == .title })
}

@Test func validationRejectsLongTitle() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
    let title = String(repeating: "a", count: 61)
    let errors = validator.validate(Persona(title: title))
    #expect(errors.contains { $0.field == .title })
}

@Test func validationRejectsInvalidEmails() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
  for email in ["a", "a@", "a b@c.d"] {
        let errors = validator.validate(Persona(title: "Launch", email: email))
        #expect(errors.contains { $0.field == .email })
    }
}

@Test func validationAcceptsValidEmail() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
    let errors = validator.validate(Persona(title: "Launch", email: "name@example.com"))
    #expect(!errors.contains { $0.field == .email })
}

@Test func validationNormalizesWebsite() {
    let normalized = PersonaValidator.normalizedWebsite("example.com")
    #expect(normalized == "https://example.com")
}

@Test func validationRejectsBadPhone() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
    let errors = validator.validate(Persona(title: "Launch", phone: "12"))
    #expect(errors.contains { $0.field == .phone })
}

@Test func validationRejectsFutureBirthdate() {
    let reference = Date(timeIntervalSince1970: 1_700_000_000)
    let validator = PersonaValidator(referenceDate: reference)
    let future = reference.addingTimeInterval(86_400)
    let errors = validator.validate(Persona(title: "Launch", birthdate: future))
    #expect(errors.contains { $0.field == .birthdate })
}

@Test func validationRejectsSixthGalleryImage() {
    let validator = PersonaValidator(referenceDate: Date(timeIntervalSince1970: 1_700_000_000))
    let images = (0..<6).map { _ in PersonaImage(data: Data([1]), width: 1, height: 1) }
    let errors = validator.validate(Persona(title: "Launch", galleryImages: images))
    #expect(errors.contains { $0.field == .galleryImages })
}
import Foundation
import PersonaCore
import Testing

@Test func editorDraftRoundTripsWebsiteAndFavorite() {
    let persona = Persona(
        title: "Launch",
        website: "https://example.com",
        isFavorite: true,
        syncState: .synced
    )
    let draft = PersonaEditorDraft.from(persona: persona)
    #expect(draft.website == "https://example.com")
    #expect(draft.isFavorite)

    let updated = draft.apply(to: persona)
    #expect(updated.website == persona.website)
    #expect(updated.isFavorite == persona.isFavorite)
}
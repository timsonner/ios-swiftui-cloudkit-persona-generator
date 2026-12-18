import Foundation
import PersonaCore
import Testing

@Test func searchMatchesMultipleFieldsIgnoringCase() {
    let personas = [
        Persona(title: "Launch", name: "Jamie", headline: "", email: ""),
        Persona(title: "Other", name: "", headline: "Café tour", email: ""),
        Persona(title: "Other", name: "", headline: "", email: "crew@example.com"),
    ]
    let query = PersonaListQuery(searchText: "caf")
    let result = PersonaFiltering.apply(query, to: personas)
    #expect(result.count == 1)
    #expect(result.first?.headline == "Café tour")

    let emailQuery = PersonaListQuery(searchText: "CREW")
    let emailResult = PersonaFiltering.apply(emailQuery, to: personas)
    #expect(emailResult.count == 1)
}

@Test func favoritesFilterOnlyReturnsFavorites() {
    let personas = [
        Persona(title: "A", isFavorite: false),
        Persona(title: "B", isFavorite: true),
    ]
    let query = PersonaListQuery(filter: .favorites)
    let result = PersonaFiltering.apply(query, to: personas)
    #expect(result.count == 1)
    #expect(result.first?.title == "B")
}

@Test func sortOrdersWork() {
    let now = Date()
    let personas = [
        Persona(title: "Beta", name: "Zoe", modifiedAt: now.addingTimeInterval(-10)),
        Persona(title: "Alpha", name: "Amy", modifiedAt: now),
    ]

    let byTitle = PersonaFiltering.apply(PersonaListQuery(sortOrder: .titleAscending), to: personas)
    #expect(byTitle.map(\.title) == ["Alpha", "Beta"])

    let byName = PersonaFiltering.apply(PersonaListQuery(sortOrder: .nameAscending), to: personas)
    #expect(byName.map(\.name) == ["Amy", "Zoe"])

    let byModified = PersonaFiltering.apply(PersonaListQuery(sortOrder: .recentlyModified), to: personas)
    #expect(byModified.first?.title == "Alpha")
}

@Test func exportSummaryAndJSON() throws {
    let birthdate = Date(timeIntervalSince1970: 600_000_000)
    let persona = Persona(
        title: "Launch Campaign",
        name: "Alex Morgan",
        headline: "Product storyteller",
        bio: "",
        birthdate: birthdate,
        email: "alex@example.com",
        phone: "",
        website: "https://example.com",
        isFavorite: true,
        galleryImages: [PersonaImage(data: Data([1, 2]), width: 10, height: 10)]
    )
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    formatter.locale = Locale(identifier: "en_US_POSIX")

    let summary = PersonaExport.plainTextSummary(for: persona, dateFormatter: formatter)
    #expect(summary.contains("Title: Launch Campaign"))
    #expect(summary.contains("Name: Alex Morgan"))
    #expect(!summary.contains("Bio:"))
    #expect(summary.contains("Birthday:"))
    #expect(summary.contains("Favorite: yes"))
    #expect(summary.contains("Gallery images: 1"))

    let json = try PersonaExport.jsonData(for: persona)
    let object = try JSONSerialization.jsonObject(with: json) as? [String: Any]
    #expect(object?["title"] as? String == "Launch Campaign")
    #expect(object?["profileImage"] == nil)
}
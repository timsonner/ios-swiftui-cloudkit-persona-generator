import Foundation

public enum PersonaListFilter: String, CaseIterable, Sendable {
    case all
    case favorites
}

public enum PersonaSortOrder: String, CaseIterable, Sendable {
    case recentlyModified
    case titleAscending
    case nameAscending
}

public struct PersonaListQuery: Sendable {
    public var searchText: String
    public var filter: PersonaListFilter
    public var sortOrder: PersonaSortOrder

    public init(
        searchText: String = "",
        filter: PersonaListFilter = .all,
        sortOrder: PersonaSortOrder = .recentlyModified
    ) {
        self.searchText = searchText
        self.filter = filter
        self.sortOrder = sortOrder
    }
}

public enum PersonaFiltering {
    public static func apply(_ query: PersonaListQuery, to personas: [Persona]) -> [Persona] {
        var result = personas

        switch query.filter {
        case .all:
            break
        case .favorites:
            result = result.filter(\.isFavorite)
        }

        let needle = query.searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !needle.isEmpty {
            result = result.filter { persona in
                matches(persona.title, needle: needle)
                    || matches(persona.name, needle: needle)
                    || matches(persona.headline, needle: needle)
                    || matches(persona.email, needle: needle)
            }
        }

        switch query.sortOrder {
        case .recentlyModified:
            result.sort { $0.modifiedAt > $1.modifiedAt }
        case .titleAscending:
            result.sort {
                $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
            }
        case .nameAscending:
            result.sort {
                let left = $0.name.isEmpty ? $0.title : $0.name
                let right = $1.name.isEmpty ? $1.title : $1.name
                return left.localizedCaseInsensitiveCompare(right) == .orderedAscending
            }
        }

        return result
    }

    private static func matches(_ value: String, needle: String) -> Bool {
        value.localizedStandardContains(needle)
    }
}
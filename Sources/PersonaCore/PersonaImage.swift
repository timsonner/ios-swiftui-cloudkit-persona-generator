import Foundation

public struct PersonaImage: Codable, Equatable, Sendable, Hashable {
    public var data: Data
    public var width: Int
    public var height: Int

    public init(data: Data, width: Int, height: Int) {
        self.data = data
        self.width = width
        self.height = height
    }
}
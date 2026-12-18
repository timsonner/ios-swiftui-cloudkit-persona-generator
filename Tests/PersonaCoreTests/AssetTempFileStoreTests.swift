import Foundation
import PersonaCore
import Testing

@Test func assetTempFilesUseDistinctPaths() throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let store = AssetTempFileStore(fileManager: .default, temporaryDirectory: directory)

    let payloadA = Data("alpha".utf8)
    let payloadB = Data("beta".utf8)
    let payloadC = Data("gamma".utf8)

    let urlA = try store.write(data: payloadA, fileExtension: "png")
    let urlB = try store.write(data: payloadB, fileExtension: "png")
    let urlC = try store.write(data: payloadC, fileExtension: "png")

    #expect(urlA != urlB)
    #expect(urlB != urlC)
    #expect(urlA.path.hasPrefix(directory.path))
    #expect(urlB.path.hasPrefix(directory.path))
    #expect(urlC.path.hasPrefix(directory.path))

    #expect(try Data(contentsOf: urlA) == payloadA)
    #expect(try Data(contentsOf: urlB) == payloadB)
    #expect(try Data(contentsOf: urlC) == payloadC)

    store.cleanup()
    #expect(!FileManager.default.fileExists(atPath: urlA.path))
    #expect(!FileManager.default.fileExists(atPath: urlB.path))
    #expect(!FileManager.default.fileExists(atPath: urlC.path))
}
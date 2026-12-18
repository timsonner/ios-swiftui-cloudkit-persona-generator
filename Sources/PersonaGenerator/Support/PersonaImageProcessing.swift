#if canImport(UIKit)
import PersonaCore
import UIKit

enum PersonaImageProcessing {
    static func personaImage(from data: Data, maxDimension: CGFloat = 1600, quality: CGFloat = 0.82) -> PersonaImage? {
        guard let source = UIImage(data: data) else {
            return nil
        }
        let normalized = normalizeOrientation(source)
        let scaled = downscale(normalized, maxDimension: maxDimension)
        guard let jpeg = scaled.jpegData(compressionQuality: quality) else {
            return nil
        }
        return PersonaImage(
            data: jpeg,
            width: Int(scaled.size.width),
            height: Int(scaled.size.height)
        )
    }

    private static func normalizeOrientation(_ image: UIImage) -> UIImage {
        if image.imageOrientation == .up {
            return image
        }
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = image.scale
        let renderer = UIGraphicsImageRenderer(size: image.size, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func downscale(_ image: UIImage, maxDimension: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxDimension else {
            return image
        }
        let scale = maxDimension / longest
        let target = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: target, format: format)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
#endif

#if canImport(SwiftUI) && canImport(UIKit)
import SwiftUI

struct PersonaUIImageView: View {
    var personaImage: PersonaImage?
    var monogramSeed: String

    var body: some View {
        if let personaImage, let uiImage = UIImage(data: personaImage.data) {
            Image(uiImage: uiImage)
                .resizable()
                .scaledToFill()
        } else {
            ZStack {
                BrandChrome.monogramGradient(seed: monogramSeed)
                Text(monogram(from: monogramSeed))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(.white)
            }
        }
    }

    private func monogram(from seed: String) -> String {
        let parts = seed.split(separator: " ")
        if parts.count >= 2 {
            return String(parts[0].prefix(1) + parts[1].prefix(1)).uppercased()
        }
        return String(seed.prefix(2)).uppercased()
    }
}
#endif
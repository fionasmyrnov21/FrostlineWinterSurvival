import ImageIO
import UIKit

struct ProfileService {
    let store: PersistenceService
    var file: URL { store.root.appendingPathComponent("portrait.jpg") }
    func load() -> UIImage? { UIImage(contentsOfFile: file.path) }
    func read(_ data: Data) throws -> UIImage {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
            let cg = CGImageSourceCreateThumbnailAtIndex(
                source, 0,
                [
                    kCGImageSourceCreateThumbnailFromImageAlways: true,
                    kCGImageSourceCreateThumbnailWithTransform: true,
                    kCGImageSourceThumbnailMaxPixelSize: 2048,
                ] as CFDictionary)
        else { throw RuleError("The photograph could not be read.") }
        return UIImage(cgImage: cg)
    }
    func save(_ img: UIImage, zoom: CGFloat, offset: CGSize) throws {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        let image = UIGraphicsImageRenderer(size: CGSize(width: 512, height: 512), format: format).image { _ in
            let scale = max(512 / img.size.width, 512 / img.size.height) * zoom
            let w = img.size.width * scale
            let h = img.size.height * scale
            let x = (512 - w) / 2 + offset.width * 512
            let y = (512 - h) / 2 + offset.height * 512
            img.draw(in: CGRect(x: x.limited(512 - w, 0), y: y.limited(512 - h, 0), width: w, height: h))
        }
        guard let bytes = image.jpegData(compressionQuality: 0.83) else { throw RuleError("The photograph could not be saved.") }
        try store.prepare()
        try bytes.write(to: file, options: .atomic)
    }
    func remove() throws { if FileManager.default.fileExists(atPath: file.path) { try FileManager.default.removeItem(at: file) } }
}

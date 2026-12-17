import SwiftUI
import ImageIO

/// Dart resolves only visible cover IDs via the existing cache. Do not issue
/// a second URLSession request, bypass the proxy, or decode full-size covers.
struct CcCachedArtwork: View {
  let key: String
  let symbol: String
  let loadPath: () async -> String?
  @State private var artwork: UIImage?
  @State private var loadedKey: String?

  var body: some View {
    Rectangle()
      .fill(Color(uiColor: .tertiarySystemFill))
      .overlay {
        if let artwork, loadedKey == key {
          Image(uiImage: artwork).resizable().scaledToFill()
        } else {
          Image(systemName: symbol).foregroundStyle(.secondary)
        }
      }
      .clipped()
      .accessibilityHidden(true)
      .task(id: key) {
        guard !key.isEmpty else { return }
        if loadedKey == key, artwork != nil { return }
        guard let path = await loadPath(), !Task.isCancelled else { return }
        let thumbnail = await Task.detached(priority: .utility) {
          guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else {
            return nil as CGImage?
          }
          let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512,
            kCGImageSourceShouldCacheImmediately: true,
          ]
          return CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        }.value
        guard !Task.isCancelled, let thumbnail else { return }
        artwork = UIImage(cgImage: thumbnail)
        loadedKey = key
      }
  }
}

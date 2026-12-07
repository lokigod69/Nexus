import SwiftUI
import UIKit

/// Fast in-memory + disk-cached thumbnail loader for WhatsApp/Apple News-grade Stream cards.
/// Avoids SwiftUI `AsyncImage` flicker/re-fetch during 120Hz scrolling.
final class NexusImageCache {
    static let shared = NexusImageCache()

    private let cache: NSCache<NSURL, UIImage> = {
        let c = NSCache<NSURL, UIImage>()
        c.countLimit = 120
        c.totalCostLimit = 64 * 1024 * 1024
        return c
    }()

    private let session: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.urlCache = URLCache(memoryCapacity: 32 * 1024 * 1024, diskCapacity: 128 * 1024 * 1024)
        cfg.requestCachePolicy = .returnCacheDataElseLoad
        cfg.timeoutIntervalForRequest = 10
        return URLSession(configuration: cfg)
    }()

    func cachedImage(for url: URL) -> UIImage? {
        cache.object(forKey: url as NSURL)
    }

    func load(url: URL) async -> UIImage? {
        if let hit = cachedImage(for: url) {
            return hit
        }
        var req = URLRequest(url: url)
        req.setValue("Mozilla/5.0 (iPhone; CPU iPhone OS 18_0 like Mac OS X) AppleWebKit/605.1.15", forHTTPHeaderField: "User-Agent")
        guard let (data, response) = try? await session.data(for: req),
              let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode),
              let img = UIImage(data: data) else {
            return nil
        }
        let cost = Int(img.size.width * img.size.height * img.scale * img.scale * 4)
        cache.setObject(img, forKey: url as NSURL, cost: max(1, cost))
        return img
    }
}

/// Crisp rounded media hero thumbnail with subtle specular rim, optional video pill, and zero-flicker cache.
struct CachedThumbnailView: View {
    let url: URL
    let skin: NexusSkin
    var height: CGFloat = 158
    var cornerRadius: CGFloat = 14
    var isVideo: Bool = false
    var sourceBadgeText: String? = nil

    @State private var image: UIImage?
    @State private var failed = false

    init(
        url: URL,
        skin: NexusSkin,
        height: CGFloat = 158,
        cornerRadius: CGFloat = 14,
        isVideo: Bool = false,
        sourceBadgeText: String? = nil
    ) {
        self.url = url
        self.skin = skin
        self.height = height
        self.cornerRadius = cornerRadius
        self.isVideo = isVideo
        self.sourceBadgeText = sourceBadgeText
        _image = State(initialValue: NexusImageCache.shared.cachedImage(for: url))
    }

    var body: some View {
        if !failed {
            ZStack {
                if let image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(maxWidth: .infinity)
                        .frame(height: height)
                        .clipped()
                        .transition(.opacity.animation(.easeOut(duration: 0.2)))
                } else {
                    LinearGradient(
                        colors: skin.isDark
                            ? [Color(hex: 0x161829), Color(hex: 0x0E101C)]
                            : [Color(hex: 0xECEEF8), Color(hex: 0xE2E6F3)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .frame(maxWidth: .infinity)
                    .frame(height: height)
                }

                // Subtle edge vignette only when video play icon or badge is present
                if isVideo || sourceBadgeText != nil {
                    LinearGradient(
                        colors: [.clear, Color.black.opacity(0.28)],
                        startPoint: .center,
                        endPoint: .bottom
                    )
                }

                // Center subtle frosted play glyph on video thumbnails
                if isVideo && image != nil {
                    Circle()
                        .fill(.ultraThinMaterial)
                        .frame(width: 44, height: 44)
                        .overlay(Circle().stroke(Color.white.opacity(0.65), lineWidth: 1))
                        .overlay {
                            Image(systemName: "play.fill")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundStyle(.white)
                                .offset(x: 1.5)
                        }
                        .shadow(color: Color.black.opacity(0.32), radius: 10, y: 4)
                }

                // Bottom-right subtle source/open badge
                if let sourceBadgeText, image != nil {
                    VStack {
                        Spacer()
                        HStack {
                            Spacer()
                            HStack(spacing: 4) {
                                Text(sourceBadgeText)
                                    .font(.system(size: 11, weight: .semibold))
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color.black.opacity(0.58), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.28), lineWidth: 0.7))
                            .padding(10)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: height)
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .stroke(skin.isDark ? Color.white.opacity(0.14) : Color.black.opacity(0.06), lineWidth: 0.8)
            )
            .task(id: url) {
                if image == nil {
                    let loaded = await NexusImageCache.shared.load(url: url)
                    if let loaded {
                        image = loaded
                    } else {
                        failed = true
                    }
                }
            }
        }
    }
}

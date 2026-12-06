import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Native iOS Share Extension entry point. Extracts the shared URL, optional page/post title,
/// or text from X, Safari, GitHub, or any iOS app and presents the translucent SwiftUI
/// `ShareCaptureSheet` directly over the host app without leaving it.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        modalPresentationStyle = .overFullScreen

        extractSharedPayload { [weak self] content, excerpt in
            DispatchQueue.main.async {
                self?.presentSheet(initialContent: content, initialExcerpt: excerpt)
            }
        }
    }

    private func presentSheet(initialContent: String, initialExcerpt: String?) {
        let host = UIHostingController(
            rootView: ShareCaptureSheet(
                sharedContent: initialContent,
                sharedExcerpt: initialExcerpt,
                onCancel: { [weak self] in
                    self?.extensionContext?.cancelRequest(
                        withError: NSError(domain: "com.deepbluedodo.nexus.share", code: 0)
                    )
                },
                onComplete: { [weak self] in
                    self?.extensionContext?.completeRequest(returningItems: nil)
                }
            )
        )
        host.view.backgroundColor = .clear
        addChild(host)
        host.view.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
        ])
        host.didMove(toParent: self)
    }

    private func extractSharedPayload(completion: @escaping (String, String?) -> Void) {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            completion("", nil)
            return
        }

        let itemTitle = items
            .compactMap { $0.attributedContentText?.string ?? $0.attributedTitle?.string }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first(where: { !$0.isEmpty })

        let providers = items.flatMap { $0.attachments ?? [] }

        if let urlProvider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.url.identifier) }) {
            urlProvider.loadItem(forTypeIdentifier: UTType.url.identifier, options: nil) { item, _ in
                let rawURL: String
                if let url = item as? URL {
                    rawURL = url.absoluteString
                } else if let str = item as? String {
                    rawURL = str
                } else if let data = item as? Data, let str = String(data: data, encoding: .utf8) {
                    rawURL = str
                } else {
                    rawURL = ""
                }
                let cleanURL = rawURL.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanExcerpt = (itemTitle != nil && itemTitle != cleanURL) ? itemTitle : nil
                completion(cleanURL, cleanExcerpt)
            }
            return
        }

        if let textProvider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) }) {
            textProvider.loadItem(forTypeIdentifier: UTType.plainText.identifier, options: nil) { item, _ in
                let raw = (item as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                // If shared plain text contains an embedded URL (common from X / Threads / Slack), extract it cleanly
                if let extractedURL = Self.firstHTTPURL(in: raw) {
                    let remainder = raw.replacingOccurrences(of: extractedURL, with: "")
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    let excerpt = remainder.isEmpty ? itemTitle : remainder
                    completion(extractedURL, excerpt)
                } else {
                    completion(raw, nil)
                }
            }
            return
        }

        completion(itemTitle ?? "", nil)
    }

    private static func firstHTTPURL(in text: String) -> String? {
        guard let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue) else {
            return nil
        }
        let range = NSRange(text.startIndex..<text.endIndex, in: text)
        for match in detector.matches(in: text, options: [], range: range) {
            if let url = match.url, let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" {
                return url.absoluteString
            }
        }
        return nil
    }
}

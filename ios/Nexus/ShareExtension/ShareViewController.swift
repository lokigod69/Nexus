import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// Native iOS Share Extension entry point. Extracts the shared URL or text from
/// X, Safari, GitHub, or any iOS app and presents the translucent SwiftUI
/// `ShareCaptureSheet` directly over the host app without leaving it.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear
        extractSharedContent { [weak self] content in
            DispatchQueue.main.async {
                self?.presentSheet(initialContent: content)
            }
        }
    }

    private func presentSheet(initialContent: String) {
        let host = UIHostingController(
            rootView: ShareCaptureSheet(
                sharedContent: initialContent,
                onCancel: { [weak self] in
                    self?.extensionContext?.cancelRequest(
                        withError: NSError(domain: "lol.mynexus.share", code: 0)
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

    private func extractSharedContent(completion: @escaping (String) -> Void) {
        guard let items = extensionContext?.inputItems as? [NSExtensionItem] else {
            completion("")
            return
        }

        let providers = items.flatMap { $0.attachments ?? [] }

        if let urlProvider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.url.identifier) }) {
            urlProvider.loadItem(forTypeIdentifier: UTType.url.identifier) { item, _ in
                if let url = item as? URL {
                    completion(url.absoluteString)
                } else if let str = item as? String {
                    completion(str)
                } else {
                    completion("")
                }
            }
            return
        }

        if let textProvider = providers.first(where: { $0.hasItemConformingToTypeIdentifier(UTType.plainText.identifier) }) {
            textProvider.loadItem(forTypeIdentifier: UTType.plainText.identifier) { item, _ in
                completion((item as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "")
            }
            return
        }

        completion("")
    }
}

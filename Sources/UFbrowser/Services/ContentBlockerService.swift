import Foundation
import WebKit

final class ContentBlockerService {
    static let shared = ContentBlockerService()

    private(set) var ruleList: WKContentRuleList?
    private var didStart = false
    private var handlers: [() -> Void] = []

    func load(completion: (() -> Void)? = nil) {
        if ruleList != nil {
            completion?()
            return
        }
        if let completion {
            handlers.append(completion)
        }
        guard !didStart else { return }
        didStart = true

        guard
            let url = Bundle.main.url(forResource: "blocker-rules", withExtension: "json"),
            let data = try? Data(contentsOf: url),
            let json = String(data: data, encoding: .utf8)
        else {
            finish()
            return
        }

        WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "UFbrowserBlocklist",
            encodedContentRuleList: json
        ) { [weak self] list, _ in
            DispatchQueue.main.async {
                self?.ruleList = list
                self?.finish()
            }
        }
    }

    private func finish() {
        let pending = handlers
        handlers = []
        pending.forEach { $0() }
    }
}

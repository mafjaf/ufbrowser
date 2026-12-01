import Foundation
import WebKit

final class UserscriptManager {
    static let shared = UserscriptManager()

    private var cached: [WKUserScript]?

    func scripts() -> [WKUserScript] {
        if let cached { return cached }
        let loaded = loadScripts()
        cached = loaded
        return loaded
    }

    func reload() {
        cached = nil
    }

    private func userscriptDirectory() -> URL? {
        let fileManager = FileManager.default
        guard let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let directory = base.appendingPathComponent("UFbrowser/userscripts", isDirectory: true)
        if !fileManager.fileExists(atPath: directory.path) {
            try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }

    private func loadScripts() -> [WKUserScript] {
        guard
            let directory = userscriptDirectory(),
            let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        else {
            return []
        }

        var scripts: [WKUserScript] = []
        for file in files where file.pathExtension.lowercased() == "js" {
            guard let source = try? String(contentsOf: file, encoding: .utf8) else { continue }
            let matches = parseMatches(source)
            let wrapped = wrap(source: source, matches: matches)
            scripts.append(WKUserScript(source: wrapped, injectionTime: .atDocumentEnd, forMainFrameOnly: false))
        }
        return scripts
    }

    private func parseMatches(_ source: String) -> [String] {
        var patterns: [String] = []
        for line in source.split(separator: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("// @match") || trimmed.hasPrefix("// @include") {
                let parts = trimmed.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
                if parts.count >= 3 {
                    patterns.append(String(parts[2]))
                }
            }
        }
        return patterns
    }

    private func wrap(source: String, matches: [String]) -> String {
        guard !matches.isEmpty else { return source }
        let regexes = matches.map { globToRegex($0) }
        let jsonData = (try? JSONSerialization.data(withJSONObject: regexes)) ?? Data("[]".utf8)
        let json = String(data: jsonData, encoding: .utf8) ?? "[]"
        return """
        (function(){
          try {
            var patterns = \(json);
            var href = location.href;
            var hit = patterns.some(function(p){ try { return new RegExp(p).test(href); } catch (e) { return false; } });
            if (!hit) { return; }
            \(source)
          } catch (e) { console.error('UFbrowser userscript error', e); }
        })();
        """
    }

    private func globToRegex(_ glob: String) -> String {
        var result = "^"
        for character in glob {
            switch character {
            case "*":
                result += ".*"
            case "?":
                result += "."
            case ".":
                result += "\\."
            case "/", "-", "_", ":":
                result.append(character)
            default:
                result += NSRegularExpression.escapedPattern(for: String(character))
            }
        }
        result += "$"
        return result
    }
}

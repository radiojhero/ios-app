import Foundation
import SwiftUI
import UIKit

extension String {
    func encodeURIComponent() -> String? {
        let characterSet = NSMutableCharacterSet.urlQueryAllowed
        return addingPercentEncoding(withAllowedCharacters: characterSet)
    }

    func parsePmDoc() -> String {
        do {
            var result = ""
            let json = try JSONSerialization.jsonObject(with: self.data(using: .utf8)!, options: []) as! [String: Any]
            let document = (json["content"] as! [[String: Any]])[0]

            if (document["type"] as! String == "raw") {
                result += (document["content"] as! [[String: Any]])[0]["text"] as! String
                return result
            }

            let contents = document["content"] as! [[String: Any]]
            for fragment in contents {
                let marks = fragment["marks"] as? [[String: Any]]
                var text = fragment["text"] as! String
                
                if (marks == nil) {
                    result += text
                    continue
                }
                
                for mark in marks! {
                    let attrs = mark["attrs"] as! [String: Any]
                    text = switch mark["type"] as! String {
                    case "bold": "<strong>\(text)</strong>"
                    case "italic": "<em>\(text)</em>"
                    case "b": "<b>\(text)</b>"
                    case "i": "<i>\(text)</i>"
                    case "strike": "<s>\(text)</s>"
                    case "cite": (attrs["quotes"] as? Bool ?? false) ? "“\(text)”" : "<cite>\(text)</cite>"
                    case "code": "<code>\(text)</code>"
                    case "subscript": "<sub>\(text)</sub>"
                    case "superscript": "<sup>\(text)</sup>"
                    case "highlight": "<mark>\(text)</mark>"
                    case "ruby": "<ruby>\(text)<rp>(</rp><rt>\(attrs["text"] as! String)</rt><rp>)</rp></ruby>"
                    case "language": "<span lang=\"\(attrs["lang"] as! String)\">\(text)</span>"
                    default: text
                    }
                }

                result += text
            }

            return result
        } catch {
            print(error)
        }

        return self
    }
}

extension Dictionary {
    func percentEncoded() -> Data? {
        return map { key, value in
            let escapedKey = "\(key)".encodeURIComponent() ?? ""
            let escapedValue = "\(value)".encodeURIComponent() ?? ""
            return escapedKey + "=" + escapedValue
        }
        .joined(separator: "&")
        .data(using: .utf8)
    }
}

func attributedStringFromHTML(_ html: String, _ size: CGFloat) -> AttributedString {
    let html = """
    <span style="font-family:-apple-system;font-size:\(size)px">\(html)</span>
    """

    guard let data = html.data(using: .utf8) else {
        var result = AttributedString(html)
        result.foregroundColor = Color("JHForegroundColor")
        return result
    }

    do {
        let nsAttributedString = try NSAttributedString(
            data: data,
            options: [.documentType: NSAttributedString.DocumentType.html,
                      .characterEncoding: String.Encoding.utf8.rawValue],
            documentAttributes: nil,
        )
        var result = AttributedString(nsAttributedString)
        result.foregroundColor = Color("JHForegroundColor")
        return result
    } catch {
        var result = AttributedString(html)
        result.foregroundColor = Color("JHForegroundColor")
        return result
    }
}

func getLocale() -> Locale {
    return Locale(identifier: Bundle.main.preferredLocalizations.first ?? "pt-BR")
}

@Observable
class NavigationRouter {
    var path = NavigationPath()

    func navigate(to url: URL) {
        path.append(url)
    }
}

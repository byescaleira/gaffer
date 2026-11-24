import Foundation

enum DeepLink: Equatable {
    case root
    case settings

    init(url: URL) {
        self = url.scheme == "gaffer" && url.host() == "settings" ? .settings : .root
    }

    static func handles(_ url: URL) -> Bool {
        url.scheme == "gaffer"
    }
}

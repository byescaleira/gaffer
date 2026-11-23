import Foundation
import GafferDomain
import Observation

@MainActor @Observable
final class AboutModel {
    let lottieURL = URL(string: "https://github.com/airbnb/lottie-ios")

    var shareMessage: String { String(appLocalized: "I'm using Gaffer. Take a look.") }
}

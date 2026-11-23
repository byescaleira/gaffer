import FeatureCore
import Foundation
import GafferResource
import Lottie
import Testing

struct GafferAnimationTests {
    @Test(arguments: GafferAnimation.allCases)
    func decodes(_ animation: GafferAnimation) throws {
        let json = try #require(GafferResourceAnimation.json(named: animation.rawValue))
        #expect(json.utf8.count <= 120_000)
        let decoded = try LottieAnimation.from(data: Data(json.utf8))
        #expect(decoded.frameTime(forMarker: "intro") == 0)
        #expect(decoded.durationFrameTime(forMarker: "intro") == 45)
        #expect(decoded.frameTime(forMarker: "loop") == 45)
        #expect(decoded.durationFrameTime(forMarker: "loop") == 240)
        #expect(decoded.endFrame == 285)
    }

    @Test func staysWithinTheTotalBudget() {
        let total = GafferAnimation.allCases.reduce(0) {
            $0 + (GafferResourceAnimation.json(named: $1.rawValue)?.utf8.count ?? 0)
        }
        #expect(total <= 5_000_000)
    }
}

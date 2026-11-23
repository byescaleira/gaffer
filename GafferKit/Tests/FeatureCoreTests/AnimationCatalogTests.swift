import GafferResource
import Testing

@testable import FeatureCore

struct AnimationCatalogTests {
    @Test(arguments: GafferAnimation.allCases)
    func everyAnimationIsEmbedded(animation: GafferAnimation) {
        #expect(GafferResourceAnimation.json(named: animation.rawValue) != nil)
    }

    @Test func everyGuideHasACategoryWithItself() {
        for guide in Guide.allCases {
            #expect(guide.category.guides.contains(guide))
        }
    }
}

import CoreText
import GafferDesignSystem
import Testing

@MainActor
struct EmphasisFontTests {
    @Test func registeringResolvesTheBundledFamily() {
        EmphasisFont.register()
        EmphasisFont.register()
        let descriptor = CTFontDescriptorCreateWithAttributes(
            [kCTFontFamilyNameAttribute: EmphasisFont.family] as CFDictionary)
        let font = CTFontCreateWithFontDescriptor(descriptor, 17, nil)
        #expect(CTFontCopyFamilyName(font) as String == EmphasisFont.family)
    }
}

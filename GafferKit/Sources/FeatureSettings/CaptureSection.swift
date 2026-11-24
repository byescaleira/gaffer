import FeatureCore
import GafferDesignSystem
import GafferDomain
import SwiftUI

public struct CaptureSettingsSections: View {
    @Environment(CaptureSettings.self) private var capture
    private let mains: MainsFrequency
    private let source: MainsSource
    private let slowMotionAvailable: Bool

    public init(mains: MainsFrequency, source: MainsSource, slowMotionAvailable: Bool) {
        self.mains = mains
        self.source = source
        self.slowMotionAvailable = slowMotionAvailable
    }

    public var body: some View {
        @Bindable var capture = capture
        let text = CaptureSettingsText(settings: capture, mains: mains, source: source)
        Section {
            SettingsRow(
                "Format", symbol: "film", color: RetroColor.magenta.color, value: text.codec
            ) {
                SettingsPage("Format") { CodecChoice() }
            }
            IconRow(
                "Color", symbol: "camera.filters", color: RetroColor.plum.color,
                value: text.colorSpace)
            IconRow(
                "Resolution", symbol: "rectangle.on.rectangle", color: RetroColor.indigo.color,
                value: "4K")
            SettingsRow(
                "Frame rate", symbol: "timer", color: RetroColor.teal.color, value: text.frameRate
            ) {
                SettingsPage("Frame rate") { FrameRateChoice(mains: mains) }
            }
            Toggle(isOn: $capture.slowMotion) {
                IconRow(
                    "Slow motion", symbol: "tortoise", color: RetroColor.avocado.color,
                    value: text.slowMotion)
            }
            .disabled(!slowMotionAvailable)
        } header: {
            Text("Recording")
        } footer: {
            Text(slowMotionAvailable ? text.recordingFooter : text.slowMotionNeedsSSD)
        }
        Section {
            SettingsRow(
                "Mains frequency", symbol: "bolt", color: RetroColor.mustard.color,
                value: text.mainsValue
            ) {
                SettingsPage("Mains frequency") {
                    MainsFrequencyChoice(mains: mains, source: source)
                }
            }
        } header: {
            Text("Light (lighting)")
        } footer: {
            Text(
                "The mains frequency sets the flicker-free shutter: 1/50 in Europe, 1/60 in Brazil."
            )
        }
        Section {
            IconRow(
                "Click", symbol: "camera.shutter.button", color: RetroColor.slate.color,
                value: text.click)
            IconRow(
                "Light press", symbol: "hand.point.up", color: RetroColor.slate.color,
                value: text.lightPress)
        } header: {
            Text("Camera Control")
        }
    }
}

private struct CodecChoice: View {
    @Environment(CaptureSettings.self) private var capture

    var body: some View {
        @Bindable var capture = capture
        Section {
            Picker("Format", selection: $capture.codec) {
                ForEach(ProResCodec.allCases, id: \.self) { codec in
                    Text(CaptureSettingsText.name(of: codec)).tag(codec)
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } footer: {
            Text(
                "ProRes 422 HQ keeps the most detail. ProRes 422 lasts about half again as long on the same drive."
            )
        }
    }
}

private struct FrameRateChoice: View {
    @Environment(CaptureSettings.self) private var capture
    let mains: MainsFrequency

    var body: some View {
        @Bindable var capture = capture
        Section {
            Picker("Frame rate", selection: $capture.frameRate) {
                Text(CaptureSettingsText.automaticFrameRate(for: mains)).tag(FrameRate?.none)
                ForEach(FrameRate.allCases, id: \.self) { rate in
                    Text(CaptureSettingsText.name(of: rate)).tag(FrameRate?.some(rate))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } footer: {
            Text(
                "Automatic follows the mains frequency: 25 fps in 50 Hz countries, 30 fps in 60 Hz countries."
            )
        }
    }
}

private struct MainsFrequencyChoice: View {
    @Environment(CaptureSettings.self) private var capture
    let mains: MainsFrequency
    let source: MainsSource

    var body: some View {
        @Bindable var capture = capture
        let text = CaptureSettingsText(settings: capture, mains: mains, source: source)
        Section {
            Picker("Mains frequency", selection: $capture.manualMains) {
                Text("Automatic").tag(MainsFrequency?.none)
                ForEach(MainsFrequency.allCases, id: \.self) { frequency in
                    Text(CaptureSettingsText.name(of: frequency)).tag(
                        MainsFrequency?.some(frequency))
                }
            }
            .pickerStyle(.inline)
            .labelsHidden()
        } footer: {
            Text(text.mainsFooter)
        }
    }
}

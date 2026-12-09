import Foundation
import GafferDomain
import Testing

struct MainsFrequencyTests {
    @Test(arguments: [
        ("Europe/Lisbon", MainsFrequency.hz50), ("America/Sao_Paulo", .hz60),
        ("America/Argentina/Buenos_Aires", .hz50), ("Asia/Riyadh", .hz60),
        ("Asia/Seoul", .hz60), ("Europe/Madrid", .hz50), ("America/New_York", .hz60),
    ])
    func readsTheGridFromTheTimeZone(identifier: String, expected: MainsFrequency) throws {
        let zone = try #require(TimeZone(identifier: identifier))
        #expect(MainsFrequency(timeZone: zone) == expected)
    }

    @Test func splitsJapanByLongitude() throws {
        let tokyo = try #require(TimeZone(identifier: "Asia/Tokyo"))
        #expect(MainsFrequency(latitude: 35.68, longitude: 139.69, timeZone: tokyo) == .hz50)
        #expect(MainsFrequency(latitude: 34.69, longitude: 135.50, timeZone: tokyo) == .hz60)
        #expect(MainsFrequency(timeZone: tokyo) == .hz50)
    }

    @Test func ignoresTheLocationOutsideJapan() throws {
        let lisbon = try #require(TimeZone(identifier: "Europe/Lisbon"))
        #expect(MainsFrequency(latitude: 38.7, longitude: 140, timeZone: lisbon) == .hz50)
    }
}

struct ShutterRuleTests {
    @Test(arguments: [
        (MainsFrequency.hz50, FrameRate.fps25, false, 50), (.hz50, .fps24, false, 50),
        (.hz50, .fps25, true, 100), (.hz60, .fps30, false, 60), (.hz60, .fps24, false, 60),
        (.hz60, .fps30, true, 120), (.hz50, .fps30, false, 50), (.hz60, .fps25, true, 120),
    ])
    func keepsTheShutterFlickerFree(
        mains: MainsFrequency, rate: FrameRate, slowMotion: Bool, expected: Int
    ) {
        #expect(
            ShutterRule.denominator(mains: mains, frameRate: rate, slowMotion: slowMotion)
                == expected)
    }

    @Test func picksTheFrameRateOfTheGrid() {
        #expect(FrameRate.standard(for: .hz50) == .fps25)
        #expect(FrameRate.standard(for: .hz60) == .fps30)
        #expect(FrameRate.fps24.slowMotionFramesPerSecond == 48)
    }
}

struct RecordingProfileTests {
    @Test func proResHQAt25FramesUsesAbout4Point4GigabytesPerMinute() {
        let profile = RecordingProfile(codec: .hq, frameRate: .fps25)
        let perMinute = profile.bytesPerSecond * 60 / 1_000_000_000
        #expect(abs(perMinute - 4.42) < 0.02)
    }

    @Test func fourHundredTwelveGigabytesHoldNinetyThreeMinutes() {
        let storage = StorageStatus(destination: .externalSSD, freeBytes: 412_000_000_000)
        #expect(storage.minutesLeft(profile: RecordingProfile(frameRate: .fps25)) == 93)
    }

    @Test func proRes422HoldsAboutHalfAgainAsLong() {
        let storage = StorageStatus(destination: .externalSSD, freeBytes: 412_000_000_000)
        let standard = storage.minutesLeft(
            profile: RecordingProfile(codec: .standard, frameRate: .fps25))
        #expect(standard == 139)
    }

    @Test func slowMotionDoublesTheRate() {
        let base = RecordingProfile(frameRate: .fps25)
        let slow = RecordingProfile(frameRate: .fps25, slowMotion: true)
        #expect(slow.framesPerSecond == 50)
        #expect(abs(slow.bytesPerSecond - base.bytesPerSecond * 2) < 1)
    }

    @Test func keepsOneGigabyteFree() {
        #expect(
            StorageStatus(destination: .iPhone, freeBytes: 5_000_000_000).maximumFileSize
                == 4_000_000_000)
        #expect(StorageStatus(destination: .iPhone, freeBytes: 500_000_000).maximumFileSize == 0)
    }
}

struct ExposureDecisionTests {
    @Test func keepsTheBaseShutterWhenTheISOFits() {
        let decision = ExposureDecision.decide(
            requiredISO: 800, minimumISO: 100, maximumISO: 6400, baseShutterDenominator: 50)
        #expect(decision.iso == 800)
        #expect(decision.shutterDenominator == 50)
    }

    @Test func raisesTheShutterInBrightSunWithoutND() {
        let decision = ExposureDecision.decide(
            requiredISO: 25, minimumISO: 100, maximumISO: 6400, baseShutterDenominator: 50)
        #expect(decision.iso == 100)
        #expect(decision.shutterDenominator == 200)
        #expect(abs(decision.offsetStops) < 0.01)
    }

    @Test func stopsAtOneEightThousandth() {
        let decision = ExposureDecision.decide(
            requiredISO: 0.1, minimumISO: 100, maximumISO: 6400, baseShutterDenominator: 50)
        #expect(decision.shutterDenominator == 8000)
    }

    @Test func ignoresChangesSmallerThanASixthOfAStop() {
        #expect(
            !ExposureDecision.shouldApply(
                currentISO: 800, targetISO: 820, currentShutterDenominator: 50,
                targetShutterDenominator: 50))
        #expect(
            ExposureDecision.shouldApply(
                currentISO: 800, targetISO: 1000, currentShutterDenominator: 50,
                targetShutterDenominator: 50))
    }
}

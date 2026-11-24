import Foundation
import GafferDomain
import Testing

struct PreflightTests {
    static let ssd = StorageStatus(destination: .externalSSD, freeBytes: 412_000_000_000)

    static func input(
        camera: CameraAuthorization = .authorized, microphoneAllowed: Bool = true,
        externalStorageAllowed: Bool = true, ssdConnected: Bool = true,
        recordOnIPhoneAccepted: Bool = false, storage: StorageStatus? = ssd,
        thermal: ThermalLevel = .nominal, audioSignal: Bool = true
    ) -> PreflightInput {
        PreflightInput(
            camera: camera, microphoneAllowed: microphoneAllowed,
            externalStorageAllowed: externalStorageAllowed, ssdConnected: ssdConnected,
            recordOnIPhoneAccepted: recordOnIPhoneAccepted, storage: storage,
            profile: RecordingProfile(frameRate: .fps25), thermal: thermal, audioSignal: audioSignal
        )
    }

    @Test func staysQuietWhenEverythingIsReady() {
        #expect(PreflightNotice.current(for: Self.input(), acknowledgedHot: false) == nil)
    }

    @Test func asksForTheSSDBeforeTheHeat() {
        let iPhone = StorageStatus(destination: .iPhone, freeBytes: 170_000_000_000)
        let input = Self.input(ssdConnected: false, storage: iPhone, thermal: .serious)
        #expect(
            PreflightNotice.current(for: input, acknowledgedHot: false)
                == .noSSD(minutesOnIPhone: 38))
    }

    @Test func showsTheHeatOnceTheSSDIsConnected() {
        #expect(
            PreflightNotice.current(for: Self.input(thermal: .serious), acknowledgedHot: false)
                == .hot)
    }

    @Test func foldsTheHeatAwayAfterGotIt() {
        #expect(
            PreflightNotice.current(for: Self.input(thermal: .serious), acknowledgedHot: true)
                == nil)
        #expect(
            PreflightNotice.current(for: Self.input(thermal: .critical), acknowledgedHot: true)
                == .hot)
    }

    @Test func warnsBelowTenMinutes() {
        let low = StorageStatus(destination: .externalSSD, freeBytes: 40_000_000_000)
        #expect(
            PreflightNotice.current(for: Self.input(storage: low), acknowledgedHot: false)
                == .lowSpace(minutes: 9))
    }

    @Test func blocksRecordingBelowOneMinute() throws {
        let full = StorageStatus(destination: .externalSSD, freeBytes: 2_000_000_000)
        let notice = try #require(
            PreflightNotice.current(for: Self.input(storage: full), acknowledgedHot: false))
        #expect(notice == .noSpace)
        #expect(notice.blocksRecording)
    }

    @Test func recordsOnTheIPhoneOnceAccepted() {
        let iPhone = StorageStatus(destination: .iPhone, freeBytes: 170_000_000_000)
        let input = Self.input(ssdConnected: false, recordOnIPhoneAccepted: true, storage: iPhone)
        #expect(PreflightNotice.current(for: input, acknowledgedHot: false) == nil)
    }

    @Test func reportsDeniedStorageAccess() {
        let input = Self.input(externalStorageAllowed: false)
        #expect(
            PreflightNotice.current(for: input, acknowledgedHot: false) == .externalStorageDenied)
    }

    @Test func leavesMissingAudioForLast() {
        let input = Self.input(thermal: .serious, audioSignal: false)
        #expect(PreflightNotice.current(for: input, acknowledgedHot: false) == .hot)
        #expect(
            PreflightNotice.current(for: Self.input(audioSignal: false), acknowledgedHot: false)
                == .noAudio)
    }

    @Test func neverBlocksForHeatOrMissingSSD() {
        #expect(!PreflightNotice.hot.blocksRecording)
        #expect(!PreflightNotice.noSSD(minutesOnIPhone: 38).blocksRecording)
        #expect(PreflightNotice.cameraDenied.blocksRecording)
    }
}

struct MeterAndTakeTests {
    @Test func bucketsLumaIntoSixtyFourBins() {
        let ramp = (0..<256).map { UInt8($0) }
        let bins = Histogram.bins(luma: ramp)
        #expect(bins.count == 64)
        #expect(bins.allSatisfy { $0 == 1 })
        let flat = Histogram.bins(luma: [UInt8](repeating: 128, count: 100))
        #expect(flat[32] == 1)
        #expect(flat.filter { $0 > 0 }.count == 1)
    }

    @Test func namesTakesLikeACinemaCamera() {
        let first = TakeName.next(after: nil, driveChanged: false)
        #expect(first.fileStem == "A001_C001")
        let second = TakeName.next(after: first, driveChanged: false)
        #expect(second.fileStem == "A001_C002")
        let newDrive = TakeName.next(after: second, driveChanged: true)
        #expect(newDrive.fileStem == "A002_C001")
        #expect(newDrive.reelName == "A002")
    }

    @Test func writesTheVersionedSidecarWithoutLocation() throws {
        let locked = LockedSettings(
            iso: 800, shutterDenominator: 50, kelvin: 3200, tint: 0, exposureBias: 0.3, lens: .mm24)
        let sidecar = TakeSidecar(
            name: TakeName(reel: 1, clip: 3), startedAt: Date(timeIntervalSince1970: 1_795_500_000),
            durationSeconds: 72, device: "iPhone 17 Pro Max",
            profile: RecordingProfile(frameRate: .fps25),
            locked: locked, mains: .hz50, mainsSource: .location, audio: true)
        let data = try sidecar.encoded()
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        #expect(object["format"] as? String == "gaffer.take.v1")
        #expect(object["clip"] as? String == "A001_C003")
        #expect(object["shutterDenominator"] as? Int == 50)
        #expect(object["mainsSource"] as? String == "location")
        #expect(object["colorSpace"] as? String == "appleLog2")
        let forbidden = ["latitude", "longitude", "location", "place", "city"]
        #expect(object.keys.allSatisfy { !forbidden.contains($0) })
        #expect(try TakeSidecar.decode(data) == sidecar)
    }
}

import Foundation
import GafferShare
import Testing

struct XDRTests {
    @Test func valuesRoundTripWithPadding() throws {
        var writer = XDRWriter()
        writer.uint32(7)
        writer.uint64(1 << 40)
        writer.bool(true)
        writer.string("abcde")
        writer.int32(-2)
        #expect(writer.data.count == 4 + 8 + 4 + 4 + 8 + 4)
        var reader = XDRReader(writer.data)
        let read1 = try reader.uint32()
        #expect(read1 == 7)
        let read2 = try reader.uint64()
        #expect(read2 == 1 << 40)
        let read3 = try reader.bool()
        #expect(read3)
        let read4 = try reader.string()
        #expect(read4 == "abcde")
        let read5 = try reader.int32()
        #expect(read5 == -2)
        #expect(reader.remaining == 0)
    }

    @Test func shortInputIsRejected() {
        var reader = XDRReader(Data([0, 0]))
        #expect(throws: XDRError.truncated) { try reader.uint32() }
    }

    @Test func oversizedOpaqueIsRejected() {
        var writer = XDRWriter()
        writer.uint32(5000)
        var reader = XDRReader(writer.data)
        #expect(throws: XDRError.tooLong) { try reader.opaque(limit: 64) }
    }

    @Test func recordsAreFramedAndReassembled() throws {
        let framed = RecordMarking.frame(Data([1, 2, 3]))
        let header = try RecordMarking.header(framed.prefix(4))
        #expect(header.length == 3)
        #expect(header.isLast)
        var assembler = RecordAssembler(limit: 8)
        let partial = try assembler.add(fragment: Data([1, 2]), isLast: false)
        #expect(partial == nil)
        let whole = try assembler.add(fragment: Data([3]), isLast: true)
        #expect(whole == Data([1, 2, 3]))
        #expect(throws: XDRError.tooLong) {
            try assembler.add(fragment: Data(count: 9), isLast: true)
        }
    }

    @Test func peerGateAdmitsOnlyAllowedLocalHosts() {
        var gate = SharePeerGate(allowed: ["192.168.1.20", "8.8.8.8"])
        #expect(!gate.connects(isLoopback: false, isLocal: false))
        #expect(gate.access(host: "8.8.8.8", isLoopback: false, isLocal: false) == .refused)
        #expect(gate.connects(isLoopback: false, isLocal: true))
        #expect(gate.access(host: "192.168.1.20", isLoopback: false, isLocal: true) == .serve)
        #expect(gate.access(host: "192.168.1.30", isLoopback: false, isLocal: true) == .refused)
        #expect(!gate.connects(isLoopback: true, isLocal: true))
        gate.allowed.insert("127.0.0.1")
        #expect(gate.access(host: "127.0.0.1", isLoopback: true, isLocal: true) == .refused)
        gate.isPaused = true
        #expect(gate.access(host: "192.168.1.20", isLoopback: false, isLocal: true) == .paused)
        #expect(gate.access(host: "192.168.1.30", isLoopback: false, isLocal: true) == .refused)
        let harness = SharePeerGate(allowed: ["127.0.0.1"], admitsLoopback: true)
        #expect(harness.connects(isLoopback: true, isLocal: true))
        #expect(harness.access(host: "127.0.0.1", isLoopback: true, isLocal: true) == .serve)
        let unlisted = SharePeerGate(admitsLoopback: true)
        #expect(unlisted.access(host: "127.0.0.1", isLoopback: true, isLocal: true) == .refused)
    }

    @Test func theMeterAddsBytesFromManyTasks() async {
        let meter = TransferMeter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<100 {
                group.addTask {
                    meter.addRead(10)
                    meter.addWritten(3)
                }
            }
        }
        meter.addRead(-5)
        meter.addWritten(-5)
        #expect(meter.bytesRead == 1000)
        #expect(meter.bytesWritten == 300)
    }

    @Test func theMeterMeasuresBytesPerSecondBetweenSamples() {
        let start = ContinuousClock.now
        let meter = TransferMeter(now: start)
        meter.addRead(3000)
        meter.addWritten(1000)
        let first = meter.sample(at: start + .seconds(2))
        #expect(first == ShareMeter(bytesRead: 3000, bytesWritten: 1000, bytesPerSecond: 2000))
        #expect(first.bytesTransferred == 4000)
        let idle = meter.sample(at: start + .seconds(3))
        #expect(idle.bytesPerSecond == 0)
        #expect(idle.bytesRead == 3000)
        meter.reset(at: start + .seconds(4))
        #expect(meter.sample(at: start + .seconds(5)) == .zero)
    }
}

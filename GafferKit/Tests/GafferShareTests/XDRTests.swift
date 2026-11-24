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

    @Test func peerGatePinsTheFirstLocalHost() {
        var gate = SharePeerGate()
        let admitted1 = gate.admits(host: "8.8.8.8", isLoopback: false, isLocal: false)
        #expect(!admitted1)
        let admitted2 = gate.admits(host: "192.168.1.20", isLoopback: false, isLocal: true)
        #expect(admitted2)
        #expect(gate.pinnedHost == "192.168.1.20")
        let admitted3 = gate.admits(host: "192.168.1.30", isLoopback: false, isLocal: true)
        #expect(!admitted3)
        let admitted4 = gate.admits(host: "127.0.0.1", isLoopback: true, isLocal: true)
        #expect(!admitted4)
        var harness = SharePeerGate(admitsLoopback: true)
        let admitted5 = harness.admits(host: "127.0.0.1", isLoopback: true, isLocal: true)
        #expect(admitted5)
        #expect(harness.pinnedHost == nil)
    }

    @Test func theMeterAddsBytesFromManyTasks() async {
        let meter = TransferMeter()
        await withTaskGroup(of: Void.self) { group in
            for _ in 0..<100 { group.addTask { meter.add(10) } }
        }
        meter.add(-5)
        #expect(meter.bytes == 1000)
    }
}

import Foundation
import GafferShare
import Testing

struct RPCCredentialTests {
    private func call(flavor: UInt32, credential: Data) -> Data {
        var writer = XDRWriter()
        writer.uint32(7)
        writer.uint32(0)
        writer.uint32(2)
        writer.uint32(100_003)
        writer.uint32(3)
        writer.uint32(0)
        writer.uint32(flavor)
        writer.opaque(credential)
        writer.uint32(0)
        writer.opaque(Data())
        return writer.data
    }

    private func authSys(name: String) -> Data {
        var body = XDRWriter()
        body.uint32(1_763_550_000)
        body.string(name)
        body.uint32(501)
        body.uint32(20)
        body.uint32(0)
        return body.data
    }

    @Test func theMacSendsItsNameInTheSystemCredential() throws {
        let parsed = try RPCCall(call(flavor: 1, credential: authSys(name: "MacBook-Pro")))
        #expect(parsed.machineName == "MacBook-Pro")
        #expect(parsed.procedure == 0)
    }

    @Test func aCallWithoutCredentialHasNoName() throws {
        let parsed = try RPCCall(call(flavor: 0, credential: Data()))
        #expect(parsed.machineName == nil)
    }

    @Test func anEmptyNameIsNoName() throws {
        let parsed = try RPCCall(call(flavor: 1, credential: authSys(name: " ")))
        #expect(parsed.machineName == nil)
    }
}

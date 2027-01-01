import NIOCore
import OrderedCollections
import Testing

@testable import MySQLNIO

@Suite("MySQLChannelHandlerStateMachine Tests")
struct MySQLChannelHandlerStateMachineTests {
    @Test("Query state machine preserves status flags")
    func queryStateMachinePreservesStatusFlags() {
        let capabilities = MySQLCapabilities.baselineClientCapabilities
        let expectedStatusFlags: ServerStatusFlags = [.serverStatusAutocommit]

        var noResultsetStateMachine = MySQLChannelHandler.StateMachine<Never>.QueryStateMachine(capabilities: capabilities)
        var noResultsetPacket = ByteBuffer()
        OKPacket(
            affectedRows: 0,
            lastInsertID: 0,
            serverStatus: expectedStatusFlags,
            warningCount: 0,
            info: "",
            newSchema: nil,
            updatedSettings: [:],
            generalStateChange: false
        )
        .write(to: &noResultsetPacket, capabilities: capabilities)
        let noResultsetAction = noResultsetStateMachine.receivedResponse(packet: &noResultsetPacket)
        guard case .noResultset(let noResultsetStatusFlags) = noResultsetAction else {
            Issue.record("Expected a no-resultset response")
            return
        }
        #expect(noResultsetStatusFlags == expectedStatusFlags)

        var resultsetStateMachine = MySQLChannelHandler.StateMachine<Never>.QueryStateMachine(capabilities: capabilities)
        var resultsetStartPacket = ByteBuffer()
        resultsetStartPacket.writeEncodedInteger(0, strategy: .mySQL)
        resultsetStartPacket.writeInteger(1, as: UInt8.self)
        let resultsetStartAction = resultsetStateMachine.receivedResponse(packet: &resultsetStartPacket)
        guard case .succeedPromise(nil) = resultsetStartAction else {
            Issue.record("Expected a resultset start response")
            return
        }

        var resultsetEndPacket = ByteBuffer()
        OKPacket(
            affectedRows: 0,
            lastInsertID: 0,
            serverStatus: expectedStatusFlags,
            warningCount: 0,
            info: "",
            newSchema: nil,
            updatedSettings: [:],
            generalStateChange: false
        )
        .write(to: &resultsetEndPacket, capabilities: capabilities)
        let resultsetEndAction = resultsetStateMachine.receivedResponse(packet: &resultsetEndPacket)
        guard case .resultsetEnd(let resultsetStatusFlags) = resultsetEndAction else {
            Issue.record("Expected a resultset end response")
            return
        }
        #expect(resultsetStatusFlags == expectedStatusFlags)
    }
}

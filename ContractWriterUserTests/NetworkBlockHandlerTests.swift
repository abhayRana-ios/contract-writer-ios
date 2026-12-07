import XCTest
@testable import ContractWriterUser

final class NetworkBlockHandlerTests: XCTestCase {

    private func body(_ s: String) -> Data { Data(s.utf8) }

    func testBlockedCases() {
        XCTAssertTrue(NetworkBlockHandler.isBlocked(statusCode: 202, data: nil), "HTTP 202")
        XCTAssertTrue(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"status":202,"message":"blocked"}"#)), "body status 202")
        XCTAssertTrue(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"code":202}"#)), "body code 202")
        XCTAssertTrue(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"status_code":202}"#)), "body status_code 202")
        XCTAssertTrue(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"status":"202"}"#)), "body status as string")
    }

    func testNotBlockedCases() {
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"status":200,"data":[1,2]}"#)), "normal success")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 401, data: body(#"{"status":401}"#)), "unauthorized")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 404, data: body(#"{"status":404}"#)), "not found")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 500, data: body(#"{"status":500}"#)), "server error")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 200, data: body(#"{"status":200,"count":202}"#)), "202 in an unrelated key")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 200, data: body("[1,2,3]")), "array body")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 200, data: Data()), "empty body")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: nil, data: nil), "no response at all")
        XCTAssertFalse(NetworkBlockHandler.isBlocked(statusCode: 200, data: Data([0xFF, 0xFE, 0x00])), "non-utf8 body")
    }

    func testMessageAndError() {
        XCTAssertEqual(NetworkBlockHandler.message, "Network error, try changing to other network")
        let err = NetworkBlockHandler.error()
        XCTAssertEqual(err.code, 202)
        XCTAssertEqual(err.localizedDescription, "Network error, try changing to other network")
    }

    func testMonitorIsRegisteredOnSharedSession() {
        // The shared session must carry the catch-all monitor, otherwise a 202 on a
        // call site that forgets to check would never reach the user.
        func dump(_ value: Any, depth: Int = 0) -> String {
            guard depth < 6 else { return "" }
            let mirror = Mirror(reflecting: value)
            if mirror.children.isEmpty { return String(describing: type(of: value)) }
            return String(describing: type(of: value)) + " " +
                mirror.children.map { dump($0.value, depth: depth + 1) }.joined(separator: " ")
        }
        let tree = dump(NetworkSession.shared.eventMonitor)
        XCTAssertTrue(tree.contains("NetworkBlockMonitor"),
                      "NetworkBlockMonitor not attached to NetworkSession.shared — got: \(tree)")
    }
}

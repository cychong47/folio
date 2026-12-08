import XCTest
@testable import Photolog

final class TailscaleServeAddressTests: XCTestCase {
    func testFindsDedicatedHTTPSProxy() {
        let json = #"{"TCP":{"443":{"HTTPS":true}},"Web":{"example.tail.test:443":{"Handlers":{"/":{"Proxy":"http://localhost:5001"},"/photostory":{"Proxy":"http://127.0.0.1:8768"}}}}}"#
        XCTAssertEqual(TailscaleServeAddress.address(from: Data(json.utf8)), "https://example.tail.test/photostory/")
    }

    func testRejectsRootOnlyAndUnrelatedServices() {
        let json = #"{"TCP":{"443":{"HTTPS":true}},"Web":{"example.tail.test:443":{"Handlers":{"/":{"Proxy":"http://127.0.0.1:8768"},"/photostory":{"Proxy":"http://127.0.0.1:9999"}}}}}"#
        XCTAssertNil(TailscaleServeAddress.address(from: Data(json.utf8)))
    }

    func testRejectsNonTLSProxy() {
        let json = #"{"TCP":{"443":{"HTTP":true}},"Web":{"example.tail.test:443":{"Handlers":{"/photostory":{"Proxy":"http://127.0.0.1:8768"}}}}}"#
        XCTAssertNil(TailscaleServeAddress.address(from: Data(json.utf8)))
    }
}

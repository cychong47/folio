import XCTest
@testable import Photolog

final class RemoteHTTPServerTests: XCTestCase {
    func testParsesFragmentedBody() throws {
        let partial = Data("POST /api/drafts HTTP/1.1\r\nContent-Length: 4\r\n\r\nab".utf8)
        guard case .failure(.incomplete) = RemoteHTTPServer.parse(partial) else { return XCTFail("Expected incomplete") }
        let request = try RemoteHTTPServer.parse(partial + Data("cd".utf8)).get()
        XCTAssertEqual(request.method, "POST")
        XCTAssertEqual(request.path, "/api/drafts")
        XCTAssertEqual(String(data: request.body, encoding: .utf8), "abcd")
    }

    func testRejectsAmbiguousFraming() {
        for raw in [
            "POST / HTTP/1.1\r\nContent-Length: 0\r\ncontent-length: 4\r\n\r\n",
            "POST / HTTP/1.1\r\nTransfer-Encoding: chunked\r\n\r\n",
            "POST / HTTP/1.1\r\nContent-Length: -1\r\n\r\n"
        ] {
            guard case .failure(.invalid) = RemoteHTTPServer.parse(Data(raw.utf8)) else {
                return XCTFail("Expected invalid framing")
            }
        }
    }
}

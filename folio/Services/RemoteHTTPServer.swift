import Foundation
import Network

/// Small, loopback-only HTTP transport. Tailscale Serve terminates TLS and provides remote access.
final class RemoteHTTPServer {
    struct Request {
        let method: String
        let path: String
        let headers: [String: String]
        let body: Data
    }

    struct Response {
        let status: Int
        let type: String
        let body: Data

        static func text(_ status: Int, _ message: String) -> Response {
            Response(status: status, type: "text/plain; charset=utf-8", body: Data(message.utf8))
        }
    }

    private let listener: NWListener
    private let queue = DispatchQueue(label: "com.folio.remote-http")
    private let handler: (Request, @escaping (Response) -> Void) -> Void
    private let maxRequestSize = 1_048_576

    init(port: UInt16, handler: @escaping (Request, @escaping (Response) -> Void) -> Void) throws {
        let parameters = NWParameters.tcp
        parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: NWEndpoint.Port(rawValue: port)!)
        listener = try NWListener(using: parameters)
        self.handler = handler
    }

    func start(onState: @escaping (NWListener.State) -> Void) {
        listener.stateUpdateHandler = onState
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { connection.cancel(); return }
            connection.start(queue: self.queue)
            self.receive(connection, data: Data())
        }
        listener.start(queue: queue)
    }

    func stop() { listener.cancel() }

    private func receive(_ connection: NWConnection, data: Data) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] chunk, _, complete, error in
            guard let self else { connection.cancel(); return }
            var data = data
            if let chunk { data.append(chunk) }
            guard data.count <= self.maxRequestSize else { self.send(.text(413, "Request too large"), on: connection); return }
            switch Self.parse(data) {
            case .success(let request):
                self.handler(request) { [weak self] response in self?.send(response, on: connection) }
            case .failure(let failure):
                if failure == .incomplete && !complete && error == nil {
                    self.receive(connection, data: data)
                } else {
                    self.send(.text(400, "Invalid request"), on: connection)
                }
            }
        }
    }

    enum ParseError: Error { case incomplete, invalid }

    static func parse(_ data: Data) -> Result<Request, ParseError> {
        guard let separator = data.range(of: Data("\r\n\r\n".utf8)) else { return .failure(.incomplete) }
        guard separator.lowerBound <= 16_384,
              let head = String(data: data[..<separator.lowerBound], encoding: .utf8) else { return .failure(.invalid) }
        let lines = head.components(separatedBy: "\r\n")
        let parts = (lines.first ?? "").split(separator: " ")
        guard parts.count == 3, parts[2].hasPrefix("HTTP/1."), parts[1].hasPrefix("/") else { return .failure(.invalid) }
        var headers: [String: String] = [:]
        for line in lines.dropFirst() {
            guard let colon = line.firstIndex(of: ":") else { return .failure(.invalid) }
            let key = line[..<colon].lowercased()
            guard headers[key] == nil else { return .failure(.invalid) }
            headers[key] = line[line.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        }
        guard headers["transfer-encoding"] == nil else { return .failure(.invalid) }
        let length: Int
        if let value = headers["content-length"] {
            guard let parsed = Int(value), parsed >= 0, parsed <= 1_048_576 else { return .failure(.invalid) }
            length = parsed
        } else { length = 0 }
        let body = data[separator.upperBound...]
        guard body.count >= length else { return .failure(.incomplete) }
        guard body.count == length else { return .failure(.invalid) }
        return .success(Request(method: String(parts[0]), path: String(parts[1]), headers: headers, body: Data(body)))
    }

    private func send(_ response: Response, on connection: NWConnection) {
        let reasons = [200: "OK", 400: "Bad Request", 401: "Unauthorized", 404: "Not Found", 409: "Conflict", 413: "Payload Too Large", 500: "Internal Server Error", 503: "Service Unavailable"]
        let reason = reasons[response.status] ?? "Error"
        let header = "HTTP/1.1 \(response.status) \(reason)\r\nContent-Type: \(response.type)\r\nContent-Length: \(response.body.count)\r\nCache-Control: no-store\r\nX-Content-Type-Options: nosniff\r\nConnection: close\r\n\r\n"
        var bytes = Data(header.utf8)
        bytes.append(response.body)
        connection.send(content: bytes, completion: .contentProcessed { _ in connection.cancel() })
    }
}

import Foundation

enum TailscaleServeAddress {
    private static let paths = [
        "/Applications/Tailscale.app/Contents/MacOS/Tailscale",
        "/opt/homebrew/bin/tailscale",
        "/usr/local/bin/tailscale"
    ]

    static var command: String {
        let executable = paths.first(where: FileManager.default.isExecutableFile(atPath:)) ?? "tailscale"
        return "\(executable) serve --bg --set-path=/photostory http://127.0.0.1:8768"
    }

    static func current() -> String? {
        for path in paths where FileManager.default.isExecutableFile(atPath: path) {
            let process = Process()
            let output = Pipe()
            process.executableURL = URL(fileURLWithPath: path)
            process.arguments = ["serve", "status", "--json"]
            process.standardOutput = output
            process.standardError = FileHandle.nullDevice
            do {
                try process.run()
                let data = output.fileHandleForReading.readDataToEndOfFile()
                process.waitUntilExit()
                if process.terminationStatus == 0, let address = address(from: data) {
                    return address
                }
            } catch {
                continue
            }
        }
        return nil
    }

    static func address(from data: Data) -> String? {
        guard let root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let web = root["Web"] as? [String: Any] else { return nil }
        for (hostPort, value) in web.sorted(by: { $0.key < $1.key }) {
            guard let site = value as? [String: Any],
                  let handlers = site["Handlers"] as? [String: Any],
                  let handler = handlers["/photostory"] as? [String: Any],
                  let proxy = handler["Proxy"] as? String,
                  let target = URLComponents(string: proxy),
                  target.scheme == "http", ["127.0.0.1", "localhost"].contains(target.host ?? ""),
                  target.port == Int(RemoteCurationService.port),
                  target.path.isEmpty || target.path == "/",
                  let address = URLComponents(string: "https://\(hostPort)"),
                  let host = address.host, !host.isEmpty,
                  let port = address.port, (root["TCP"] as? [String: Any])?[String(port)] is [String: Any],
                  let tcp = (root["TCP"] as? [String: Any])?[String(port)] as? [String: Any],
                  tcp["HTTPS"] as? Bool == true else { continue }
            var components = URLComponents()
            components.scheme = "https"
            components.host = host
            components.port = port == 443 ? nil : port
            components.path = "/photostory/"
            if let url = components.url { return url.absoluteString }
        }
        return nil
    }
}

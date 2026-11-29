import UIKit
import Network

/// Builds a `.mobileconfig` containing one Web Clip per app. Each clip has the generated icon as its
/// home-screen icon and the app's URL scheme as its target, so one profile install adds many icons.
enum IconProfile {
    struct Target { let scheme: String; let reliable: Bool }

    /// URL schemes that open each app. Third-party schemes are well known; several Apple apps have no
    /// public scheme, so those are flagged and may open the app without landing on its main screen.
    static func target(for app: AppIconInfo) -> Target {
        switch app.id {
        case "phone": Target(scheme: "tel://", reliable: true)
        case "messages": Target(scheme: "sms://", reliable: true)
        case "safari": Target(scheme: "x-web-search://", reliable: true)
        case "camera": Target(scheme: "camera://", reliable: false)
        case "photos": Target(scheme: "photos-redirect://", reliable: true)
        case "settings": Target(scheme: "App-prefs:", reliable: false)
        case "whatsapp": Target(scheme: "whatsapp://", reliable: true)
        case "instagram": Target(scheme: "instagram://", reliable: true)
        case "youtube": Target(scheme: "youtube://", reliable: true)
        case "gmail": Target(scheme: "googlegmail://", reliable: true)
        case "maps": Target(scheme: "maps://", reliable: true)
        case "calendar": Target(scheme: "calshow://", reliable: true)
        case "notes": Target(scheme: "mobilenotes://", reliable: true)
        case "music": Target(scheme: "music://", reliable: true)
        case "calculator": Target(scheme: "calc://", reliable: false)
        case "clock": Target(scheme: "clock-worldclock://", reliable: false)
        case "fitness": Target(scheme: "fitnessapp://", reliable: true)
        case "appstore": Target(scheme: "itms-apps://", reliable: true)
        default: Target(scheme: "https://", reliable: false)
        }
    }

    static func build(pack: IconPackSpec, apps: [AppIconInfo], iconSize: CGFloat = 400) throws -> Data {
        let org = "Aura"
        let rootID = "com.aura.icons." + UUID().uuidString.lowercased()
        let payloads: [[String: Any]] = apps.compactMap { app in
            guard let png = IconRenderer.render(app: app, pack: pack, size: iconSize, bleed: true).pngData() else { return nil }
            return [
                "PayloadType": "com.apple.webClip.managed",
                "PayloadVersion": 1,
                "PayloadIdentifier": "\(rootID).\(app.id)",
                "PayloadUUID": UUID().uuidString,
                "PayloadDisplayName": app.name,
                "PayloadOrganization": org,
                "Label": app.name,
                "URL": target(for: app).scheme,
                "FullScreen": true,
                "IsRemovable": true,
                "Precomposed": true,
                "Icon": png,
            ]
        }
        let root: [String: Any] = [
            "PayloadType": "Configuration",
            "PayloadVersion": 1,
            "PayloadIdentifier": rootID,
            "PayloadUUID": UUID().uuidString,
            "PayloadDisplayName": "\(pack.name) – Aura Icons",
            "PayloadDescription": "Adds \(payloads.count) custom app icons to your Home Screen.",
            "PayloadOrganization": org,
            "PayloadRemovalDisallowed": false,
            "PayloadContent": payloads,
        ]
        return try PropertyListSerialization.data(fromPropertyList: root, format: .xml, options: 0)
    }
}

/// Serves one file on the device's loopback interface so Safari can download it as a configuration profile.
/// Loopback only, random one-time path, stops itself after a timeout. No data leaves the phone.
final class LocalProfileServer: @unchecked Sendable {
    static let shared = LocalProfileServer()
    private var listener: NWListener?
    private let queue = DispatchQueue(label: "aura.profile-server")

    enum ServerError: LocalizedError { case failed(String)
        var errorDescription: String? { if case .failed(let m) = self { return "Couldn’t start the local server: \(m)" }; return nil } }

    /// Starts serving `data` and returns the URL to open in Safari.
    func serve(_ data: Data, timeout: TimeInterval = 240) async throws -> URL {
        stop()
        let token = UUID().uuidString.lowercased()
        let path = "/\(token)/AuraIcons.mobileconfig"
        let params = NWParameters.tcp
        params.requiredInterfaceType = .loopback
        let l = try NWListener(using: params)
        listener = l
        l.newConnectionHandler = { [queue] conn in
            conn.start(queue: queue)
            conn.receive(minimumIncompleteLength: 1, maximumLength: 8192) { req, _, _, _ in
                let head = req.flatMap { String(data: $0, encoding: .utf8) }?.components(separatedBy: "\r\n").first ?? ""
                let parts = head.split(separator: " ")
                let ok = parts.count >= 2 && parts[1] == path && (parts[0] == "GET" || parts[0] == "HEAD")
                var resp = Data()
                if ok {
                    resp.append(Data("HTTP/1.1 200 OK\r\nContent-Type: application/x-apple-aspen-config\r\nContent-Length: \(data.count)\r\nCache-Control: no-store\r\nConnection: close\r\n\r\n".utf8))
                    if parts[0] == "GET" { resp.append(data) }
                } else {
                    resp.append(Data("HTTP/1.1 404 Not Found\r\nContent-Length: 0\r\nConnection: close\r\n\r\n".utf8))
                }
                conn.send(content: resp, completion: .contentProcessed { _ in conn.cancel() })
            }
        }
        let port: NWEndpoint.Port = try await withCheckedThrowingContinuation { cont in
            var done = false
            l.stateUpdateHandler = { state in
                guard !done else { return }
                switch state {
                case .ready: if let p = l.port { done = true; cont.resume(returning: p) }
                case .failed(let e): done = true; cont.resume(throwing: ServerError.failed(e.localizedDescription))
                default: break
                }
            }
            l.start(queue: queue)
        }
        queue.asyncAfter(deadline: .now() + timeout) { [weak self, weak l] in if self?.listener === l { self?.stop() } }
        return URL(string: "http://127.0.0.1:\(port.rawValue)\(path)")!
    }

    func stop() { listener?.cancel(); listener = nil }
}

import Foundation
import Network
import Contacts

/// Servidor HTTP mínimo na rede local do iPhone.
/// O relógio (na mesma rede Wi-Fi) baixa:
///   GET /contacts.json  → contatos autorizados por você
///   GET /images.json    → lista de imagens escolhidas
///   GET /image/<n>      → a imagem em si
/// Nada é enviado para a internet.
final class LocalSyncServer: ObservableObject {
    @Published var isRunning = false
    @Published var addressText = "Servidor desligado."
    @Published var contactsAuthorized = false
    @Published var sharedImages: [Data] = []
    @Published var lastRequest = "—"

    private var listener: NWListener?
    private let port: UInt16 = 8765
    private let queue = DispatchQueue(label: "watchbridge.server")

    func requestContacts() {
        CNContactStore().requestAccess(for: .contacts) { [weak self] granted, _ in
            DispatchQueue.main.async { self?.contactsAuthorized = granted }
        }
    }

    func start() {
        guard !isRunning else { return }
        do {
            listener = try NWListener(using: .tcp, on: NWEndpoint.Port(rawValue: port)!)
        } catch {
            addressText = "Não consegui abrir a porta \(port)."
            return
        }
        listener?.newConnectionHandler = { [weak self] conn in self?.handle(conn) }
        listener?.stateUpdateHandler = { [weak self] state in
            DispatchQueue.main.async {
                switch state {
                case .ready:
                    self?.isRunning = true
                    self?.addressText = "http://\(Self.localIP()):\(self?.port ?? 8765)"
                case .failed:
                    self?.isRunning = false
                    self?.addressText = "Servidor falhou. Confira a permissão de Rede Local."
                default: break
                }
            }
        }
        listener?.start(queue: queue)
    }

    func stop() {
        listener?.cancel()
        listener = nil
        isRunning = false
        addressText = "Servidor desligado."
    }

    // MARK: - HTTP mínimo

    private func handle(_ conn: NWConnection) {
        conn.start(queue: queue)
        conn.receive(minimumIncompleteLength: 1, maximumLength: 65536) { [weak self] data, _, _, _ in
            guard let self, let data, let text = String(data: data, encoding: .utf8) else { conn.cancel(); return }
            let firstLine = text.components(separatedBy: "\r\n").first ?? ""
            let path = firstLine.components(separatedBy: " ").dropFirst().first ?? "/"
            DispatchQueue.main.async { self.lastRequest = "\(Date().formatted(date: .omitted, time: .shortened)) \(path)" }

            let (body, type): (Data, String)
            switch path {
            case "/contacts.json": (body, type) = (self.contactsJSON(), "application/json")
            case "/images.json":
                let list = (0..<self.sharedImages.count).map { "/image/\($0)" }
                (body, type) = ((try? JSONSerialization.data(withJSONObject: list)) ?? Data(), "application/json")
            default:
                if path.hasPrefix("/image/"), let n = Int(path.dropFirst(7)), self.sharedImages.indices.contains(n) {
                    (body, type) = (self.sharedImages[n], "image/jpeg")
                } else {
                    (body, type) = (Data("WatchBridge".utf8), "text/plain")
                }
            }
            let header = "HTTP/1.1 200 OK\r\nContent-Type: \(type)\r\nContent-Length: \(body.count)\r\nConnection: close\r\n\r\n"
            var out = Data(header.utf8); out.append(body)
            conn.send(content: out, completion: .contentProcessed { _ in conn.cancel() })
        }
    }

    private func contactsJSON() -> Data {
        guard contactsAuthorized else { return Data("[]".utf8) }
        let keys = [CNContactGivenNameKey, CNContactFamilyNameKey, CNContactPhoneNumbersKey] as [CNKeyDescriptor]
        let request = CNContactFetchRequest(keysToFetch: keys)
        var result: [[String: String]] = []
        try? CNContactStore().enumerateContacts(with: request) { contact, _ in
            let name = "\(contact.givenName) \(contact.familyName)".trimmingCharacters(in: .whitespaces)
            let phone = contact.phoneNumbers.first?.value.stringValue ?? ""
            if !name.isEmpty { result.append(["name": name, "phone": phone]) }
        }
        return (try? JSONSerialization.data(withJSONObject: result)) ?? Data("[]".utf8)
    }

    static func localIP() -> String {
        var address = "127.0.0.1"
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        if getifaddrs(&ifaddr) == 0 {
            var ptr = ifaddr
            while ptr != nil {
                let name = String(cString: ptr!.pointee.ifa_name)
                if name == "en0", let addr = ptr!.pointee.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) {
                    var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    getnameinfo(addr, socklen_t(addr.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST)
                    address = String(cString: host)
                }
                ptr = ptr!.pointee.ifa_next
            }
            freeifaddrs(ifaddr)
        }
        return address
    }
}

import Foundation
import Network

/// Tells viewers on the home network which figure is on this TV. It sends the
/// recipe, never a picture, takes no commands and reads nothing that it is sent.
final class Announcer {
    private let current: () -> ShowingUpdate?
    private var listener: NWListener?
    private var viewers: [ObjectIdentifier: NWConnection] = [:]
    private var heartbeat: Timer?
    private static let mostViewers = 8

    init(current: @escaping () -> ShowingUpdate?) {
        self.current = current
    }

    func start() {
        guard listener == nil else { return }
        let parameters = NWParameters.tcp
        // Home network only.
        parameters.prohibitedInterfaceTypes = [.cellular]
        guard let listener = try? NWListener(using: parameters) else { return retry() }
        listener.service = NWListener.Service(type: ShowingUpdate.service)
        listener.newConnectionHandler = { [weak self] in self?.welcome($0) }
        listener.stateUpdateHandler = { [weak self] state in
            if case .failed = state {
                self?.stop()
                self?.retry()
            }
        }
        listener.start(queue: .main)
        self.listener = listener
        heartbeat = Timer.scheduledTimer(withTimeInterval: ShowingUpdate.heartbeat, repeats: true) { [weak self] _ in
            self?.announce()
        }
    }

    func stop() {
        heartbeat?.invalidate()
        heartbeat = nil
        listener?.cancel()
        listener = nil
        viewers.values.forEach { $0.cancel() }
        viewers = [:]
        wantsRetry = false
    }

    func announce() {
        guard !viewers.isEmpty, let line = line() else { return }
        viewers.values.forEach { send(line, to: $0) }
    }

    private var wantsRetry = false

    private func retry() {
        wantsRetry = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            guard let self, self.wantsRetry else { return }
            self.wantsRetry = false
            self.start()
        }
    }

    private func welcome(_ connection: NWConnection) {
        guard viewers.count < Self.mostViewers else { return connection.cancel() }
        let id = ObjectIdentifier(connection)
        viewers[id] = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            switch state {
            case .ready:
                if let connection, let line = self?.line() { self?.send(line, to: connection) }
            case .failed, .cancelled:
                self?.viewers[id] = nil
            default:
                break
            }
        }
        // Nothing is expected; this only notices that the viewer left.
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1) { [weak connection] _, _, _, _ in
            connection?.cancel()
        }
        connection.start(queue: .main)
    }

    private func line() -> Data? {
        guard let update = current(), let json = try? JSONEncoder().encode(update) else { return nil }
        return json + Data("\n".utf8)
    }

    private func send(_ line: Data, to connection: NWConnection) {
        connection.send(content: line, completion: .contentProcessed { [weak connection] error in
            if error != nil { connection?.cancel() }
        })
    }
}

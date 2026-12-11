import Foundation

// MARK: - YakiAvisoPoller
// Reads the yAkI tower notice (~/.yaki/torre/aviso.json) every 5 s. No network.
// Same pattern as N8nPoller: a DispatchSourceTimer on a background queue.
// Publishes to AppState on the main actor, and only when the notice changes
// (a new notice, or the old one going stale), so the island is not redrawn
// for nothing.

final class YakiAvisoPoller: @unchecked Sendable {
    static let shared = YakiAvisoPoller()
    private var timer: DispatchSourceTimer?
    private var last: YakiAviso?           // only touched on `queue`
    private let queue = DispatchQueue(label: "yaki.aviso.poller", qos: .background)

    static var avisoURL: URL {
        URL(fileURLWithPath: NSHomeDirectory())
            .appendingPathComponent(".yaki/torre/aviso.json")
    }

    private init() {}

    func start() {
        guard timer == nil else { return }
        let t = DispatchSource.makeTimerSource(queue: queue)
        t.schedule(deadline: .now() + 2, repeating: 5, leeway: .seconds(1))
        t.setEventHandler { [weak self] in self?.poll() }
        t.resume()
        timer = t
    }

    private func poll() {
        let aviso = YakiAviso.load(from: Self.avisoURL, now: Date())
        guard aviso != last else { return }
        last = aviso
        Task { @MainActor in AppState.shared.yakiAviso = aviso }
    }
}

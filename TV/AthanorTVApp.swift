import SwiftUI
import UIKit

@main
struct AthanorTVApp: App {
    var body: some Scene {
        WindowGroup {
            TVRootView()
                .ignoresSafeArea()
                .background(.black)
        }
    }
}

/// Full-screen figures, drawn slowly, and that is the whole app. Select or play/pause on the
/// remote abandons the current figure and starts the next one.
struct TVRootView: View {
    @State private var host = FigureHost()
    @Environment(\.scenePhase) private var phase

    var body: some View {
        FigureSurface(host: host)
            .focusable()
            .onTapGesture { host.skip() }
            .onPlayPauseCommand { host.skip() }
            .onMoveCommand { _ in host.skip() }
            // Without this tvOS decides we are idle after a few minutes and
            // covers the app with its own screen saver, which is the one thing
            // this app exists to avoid.
            .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
            .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
            .onChange(of: phase, initial: true) { _, phase in
                switch phase {
                case .active: host.announcer.start()
                case .background: host.announcer.stop()
                default: break
                }
            }
    }
}

final class FigureHost {
    fileprivate let view: AnimatedFigureView
    let announcer: Announcer

    init() {
        let director = Director(tempo: .slow, sky: .here, settings: { SettingsStore.shared.snapshot })
        let announcer = Announcer {
            director.current(at: CACurrentMediaTime()).map { ShowingUpdate(showing: $0.showing, elapsed: $0.elapsed) }
        }
        director.onShowing = { [weak announcer] _ in announcer?.announce() }
        view = AnimatedFigureView(director: director)
        self.announcer = announcer
    }

    func skip() { view.skip() }
}

private extension Sky {
    /// The sky over the time zone's city. Close enough for the light, and it needs
    /// no location permission.
    static var here: Sky {
        let zone = TimeZone.current
        for row in ZonePlaces.table.split(separator: "\n") {
            let parts = row.split(separator: " ")
            if parts.count == 3, parts[0] == zone.identifier,
               let latitude = Double(parts[1]), let longitude = Double(parts[2]) {
                return Sky(latitude: latitude, longitude: longitude)
            }
        }
        let standard = Double(zone.secondsFromGMT()) - zone.daylightSavingTimeOffset()
        return Sky(latitude: 40, longitude: standard / 240)
    }
}

private struct FigureSurface: UIViewRepresentable {
    let host: FigureHost

    func makeUIView(context: Context) -> AnimatedFigureView { host.view }
    func updateUIView(_ uiView: AnimatedFigureView, context: Context) {}
}

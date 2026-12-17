import SwiftUI

/// `AgentSignal snapshot <popover|main|detail|setup> <file.png>` draws a view with your current data into a PNG,
/// without opening anything on screen. Used to check the layout (and later in CI).
enum Snapshot {
    @MainActor
    static func run(_ args: [String]) -> Never {
        let which = args.dropFirst().first ?? "popover"
        let output = URL(fileURLWithPath: args.dropFirst(2).first ?? "agentsignal-\(which).png")
        _ = NSApplication.shared
        let store = Store(live: false)

        let view: AnyView = switch which {
        case "main": AnyView(MainWindow().environment(store).frame(width: 1180, height: 720))
        case "setup": AnyView(SetupView().environment(store))
        case "detail":   // the popover with the first session's detail card beside it
            AnyView(HStack(alignment: .top, spacing: 8) {
                PopoverView()
                if let first = store.sessions.first { SessionDetailView(sessionID: first.id, onClose: {}) }
            }.environment(store))
        default: AnyView(PopoverView().environment(store))
        }
        // Draw on the window background in dark mode, as the app's own windows are.
        let host = NSHostingView(rootView: view.background(Color(nsColor: .windowBackgroundColor)))
        host.appearance = NSAppearance(named: .darkAqua)
        host.frame = NSRect(origin: .zero, size: host.fittingSize)

        let window = NSWindow(contentRect: host.frame, styleMask: .borderless, backing: .buffered, defer: false)
        window.contentView = host
        host.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))   // let SwiftUI finish layout

        let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: output)
        print("Wrote \(output.path) (\(Int(host.bounds.width))×\(Int(host.bounds.height)))")
        exit(0)
    }
}

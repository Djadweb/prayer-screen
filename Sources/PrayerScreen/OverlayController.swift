import AppKit
import SwiftUI

final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }

    // Swallow everything that could dismiss the overlay.
    override func keyDown(with event: NSEvent) {}
    override func cancelOperation(_ sender: Any?) {}
    override func performClose(_ sender: Any?) {}
    override func performMiniaturize(_ sender: Any?) {}
    override func performZoom(_ sender: Any?) {}
    override func close() {}
}

final class OverlayController {
    static let shared = OverlayController()

    private struct Current {
        let entries: [DuePrayer]
        let timeZone: TimeZone
        let isPreview: Bool
        let onAcknowledge: (([DuePrayer]) -> Void)?
    }

    private var windows: [OverlayWindow] = []
    private var previewTimer: Timer?
    private var current: Current?
    private var checklistModel: ChecklistModel?
    private(set) var isVisible = false

    private init() {
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { [weak self] _ in
            self?.rebuildForCurrentScreens()
        }
    }

    func show(entries: [DuePrayer],
              timeZone: TimeZone,
              preview: Bool,
              onAcknowledge: (([DuePrayer]) -> Void)? = nil) {
        guard !isVisible, !entries.isEmpty else { return }
        current = Current(entries: entries, timeZone: timeZone, isPreview: preview, onAcknowledge: onAcknowledge)
        checklistModel = ChecklistModel(entries: entries)
        isVisible = true
        buildWindows()

        if preview {
            previewTimer = Timer.scheduledTimer(withTimeInterval: 10, repeats: false) { [weak self] _ in
                self?.dismiss()
            }
        }
    }

    /// Called when the owner validates the overlay (the "I prayed" button).
    func complete() {
        guard isVisible, let current else { return }
        if !current.isPreview {
            current.onAcknowledge?(current.entries)
        }
        dismiss()
    }

    func dismiss() {
        guard isVisible else { return }
        isVisible = false
        current = nil
        checklistModel = nil
        previewTimer?.invalidate()
        previewTimer = nil
        let closing = windows
        windows.removeAll()
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.45
            context.timingFunction = CAMediaTimingFunction(name: .easeIn)
            closing.forEach { $0.animator().alphaValue = 0 }
        }, completionHandler: {
            closing.forEach { $0.orderOut(nil) }
        })
    }

    private func rebuildForCurrentScreens() {
        guard isVisible, current != nil else { return }
        let closing = windows
        windows.removeAll()
        closing.forEach { $0.orderOut(nil) }
        buildWindows()
    }

    private func buildWindows() {
        guard let current, let model = checklistModel else { return }
        for screen in NSScreen.screens {
            let window = OverlayWindow(contentRect: screen.frame,
                                      styleMask: .borderless,
                                      backing: .buffered,
                                      defer: false)
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.backgroundColor = .clear
            window.isOpaque = false
            window.hasShadow = false
            window.isMovable = false
            window.isMovableByWindowBackground = false
            window.isReleasedWhenClosed = false
            window.appearance = NSAppearance(named: .darkAqua)
            window.setFrame(screen.frame, display: true)
            window.contentView = makeContentView(for: screen,
                                                 entries: current.entries,
                                                 timeZone: current.timeZone,
                                                 isPreview: current.isPreview,
                                                 model: model)
            window.orderFrontRegardless()
            windows.append(window)
        }
        NSApp.activate(ignoringOtherApps: true)
        windows.first?.makeKey()
    }

    private func makeContentView(for screen: NSScreen,
                                 entries: [DuePrayer],
                                 timeZone: TimeZone,
                                 isPreview: Bool,
                                 model: ChecklistModel) -> NSView {
        let container = NSView(frame: NSRect(origin: .zero, size: screen.frame.size))

        let blur = NSVisualEffectView(frame: container.bounds)
        blur.material = .fullScreenUI
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.autoresizingMask = [.width, .height]
        container.addSubview(blur)

        let root = OverlayView(entries: entries,
                               timeZone: timeZone,
                               isPreview: isPreview,
                               model: model) { [weak self] in
            self?.complete()
        }
        let hosting = NSHostingView(rootView: root)
        hosting.frame = container.bounds
        hosting.autoresizingMask = [.width, .height]
        container.addSubview(hosting)

        return container
    }
}

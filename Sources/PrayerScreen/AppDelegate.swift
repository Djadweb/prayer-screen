import AppKit
import Combine
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let options: LaunchOptions
    private let settings = SettingsStore.shared
    private let location = LocationService.shared
    private var statusItem: NSStatusItem?
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private let triggersDisabled = UserDefaults.standard.bool(forKey: "PSDisableTriggers")

    init(options: LaunchOptions) {
        self.options = options
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        FontRegistrar.register()
        setupStatusItem()
        observeChanges()

        NSWorkspace.shared.notificationCenter.addObserver(self,
                                                          selector: #selector(handleWake),
                                                          name: NSWorkspace.didWakeNotification,
                                                          object: nil)

        startTimer()

        if settings.locationMode == .automatic {
            if location.status == .notDetermined {
                location.request()
            } else if location.isAuthorized {
                location.refresh()
            }
        }

        if settings.launchAtLogin, Bundle.main.bundlePath.hasPrefix("/Applications/") {
            try? LaunchAtLogin.set(enabled: true)
        }

        checkPrayers()

        if options.preview {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                self?.presentTestOverlay(persistent: false)
            }
        }
        if options.showOverlay {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                self?.presentTestOverlay(persistent: true)
            }
        }
        if options.openMenu {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { [weak self] in
                guard let self, let button = self.statusItem?.button, let menu = self.statusItem?.menu else { return }
                menu.popUp(positioning: nil, at: NSPoint(x: 0, y: button.bounds.height + 4), in: button)
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        timer?.invalidate()
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }

    // MARK: - Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = Self.crescentIcon()
            button.image?.isTemplate = true
            button.toolTip = "PrayerScreen"
        }
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
        statusItem = item
    }

    private static func crescentIcon() -> NSImage {
        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            NSColor.black.setFill()
            let outer = NSBezierPath(ovalIn: NSRect(x: 1.5, y: 2.5, width: 13, height: 13))
            let inner = NSBezierPath(ovalIn: NSRect(x: 6.5, y: 3.5, width: 11.5, height: 12))
            let crescent = NSBezierPath()
            crescent.append(outer)
            crescent.append(inner)
            crescent.windingRule = .evenOdd
            crescent.fill()

            let star = NSBezierPath()
            let cx: CGFloat = 14.2
            let cy: CGFloat = 12.6
            let r: CGFloat = 2.4
            let pinch: CGFloat = 0.5
            star.move(to: NSPoint(x: cx, y: cy + r))
            star.curve(to: NSPoint(x: cx + r, y: cy), controlPoint1: NSPoint(x: cx + pinch, y: cy + pinch), controlPoint2: NSPoint(x: cx + pinch, y: cy + pinch))
            star.curve(to: NSPoint(x: cx, y: cy - r), controlPoint1: NSPoint(x: cx + pinch, y: cy - pinch), controlPoint2: NSPoint(x: cx + pinch, y: cy - pinch))
            star.curve(to: NSPoint(x: cx - r, y: cy), controlPoint1: NSPoint(x: cx - pinch, y: cy - pinch), controlPoint2: NSPoint(x: cx - pinch, y: cy - pinch))
            star.curve(to: NSPoint(x: cx, y: cy + r), controlPoint1: NSPoint(x: cx - pinch, y: cy + pinch), controlPoint2: NSPoint(x: cx - pinch, y: cy + pinch))
            star.fill()
            return true
        }
        image.isTemplate = true
        return image
    }

    private func observeChanges() {
        location.$lastLocation
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in self?.refreshStatusTooltip() }
            .store(in: &cancellables)
        settings.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                DispatchQueue.main.async { self?.refreshStatusTooltip() }
            }
            .store(in: &cancellables)
    }

    private func refreshStatusTooltip() {
        guard let next = nextPrayer() else {
            statusItem?.button?.toolTip = "PrayerScreen · location needed"
            return
        }
        statusItem?.button?.toolTip = "Next: \(next.prayer.englishName) \(Formatters.time(next.date, in: next.timeZone)) · \(Formatters.countdown(to: next.date))"
    }

    // MARK: - Menu

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()

        if let next = nextPrayer() {
            let title = "\(next.prayer.arabicName) · \(next.prayer.englishName) \(Formatters.time(next.date, in: next.timeZone))"
            let prayerItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
            prayerItem.isEnabled = false
            menu.addItem(prayerItem)

            let countdownItem = NSMenuItem(title: "\(Formatters.countdown(to: next.date)) · \(next.locationLabel)",
                                           action: nil, keyEquivalent: "")
            countdownItem.isEnabled = false
            menu.addItem(countdownItem)
        } else {
            let item = NSMenuItem(title: "Location needed · open Settings",
                                  action: #selector(openSettings), keyEquivalent: "")
            item.target = self
            menu.addItem(item)
        }

        menu.addItem(.separator())

        let preview = NSMenuItem(title: "Preview overlay (test)", action: #selector(previewFromMenu), keyEquivalent: "")
        preview.target = self
        menu.addItem(preview)

        let catchUp = NSMenuItem(title: "Preview catch-up checklist (test)", action: #selector(previewCatchUpFromMenu), keyEquivalent: "")
        catchUp.target = self
        menu.addItem(catchUp)

        let settingsItem = NSMenuItem(title: "Settings…", action: #selector(openSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Quit PrayerScreen", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
    }

    @objc private func previewFromMenu() {
        presentTestOverlay(persistent: false)
    }

    @objc private func previewCatchUpFromMenu() {
        guard let location = settings.resolvedLocation else { return }
        let midday = DebugClock.date(hour: 16, minute: 0)
        let times = PrayerTimes.times(on: midday,
                                      latitude: location.latitude,
                                      longitude: location.longitude,
                                      timeZone: location.timeZone,
                                      method: settings.method)
        let entries = Prayer.ordered.compactMap { prayer -> DuePrayer? in
            guard let time = times[prayer], time <= midday else { return nil }
            return DuePrayer(prayer: prayer, time: time)
        }
        guard !entries.isEmpty else { return }
        OverlayController.shared.show(entries: entries, timeZone: location.timeZone, preview: true)
    }

    @objc private func openSettings() {
        SettingsWindowController.shared.show()
    }

    private func presentTestOverlay(persistent: Bool) {
        let now = DebugClock.now
        guard let location = settings.resolvedLocation else {
            OverlayController.shared.show(entries: [DuePrayer(prayer: .maghrib, time: now)],
                                          timeZone: .current,
                                          preview: !persistent)
            return
        }
        let times = PrayerTimes.times(on: now,
                                      latitude: location.latitude,
                                      longitude: location.longitude,
                                      timeZone: location.timeZone,
                                      method: settings.method)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = location.timeZone
        let dayKey = Self.dayKey(now, calendar: calendar)

        var entries = Prayer.ordered.compactMap { prayer -> DuePrayer? in
            guard let time = times[prayer], time <= now else { return nil }
            guard !PrayerShownStore.isAcknowledged(prayer, on: dayKey) else { return nil }
            return DuePrayer(prayer: prayer, time: time)
        }
        if entries.isEmpty, let next = nextPrayer() {
            entries = [DuePrayer(prayer: next.prayer, time: next.date)]
        }
        if entries.isEmpty {
            entries = [DuePrayer(prayer: .maghrib, time: now)]
        }
        OverlayController.shared.show(entries: entries, timeZone: location.timeZone, preview: !persistent)
    }

    // MARK: - Prayer scheduling

    private func startTimer() {
        let timer = Timer(timeInterval: 30, repeats: true) { [weak self] _ in
            self?.tick()
        }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    @objc private func handleWake() {
        location.refresh()
        tick()
    }

    private func tick() {
        checkPrayers()
        refreshStatusTooltip()
    }

    struct NextPrayer {
        let prayer: Prayer
        let date: Date
        let timeZone: TimeZone
        let locationLabel: String
    }

    private func nextPrayer(at now: Date = DebugClock.now) -> NextPrayer? {
        guard let location = settings.resolvedLocation else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = location.timeZone

        let today = PrayerTimes.times(on: now,
                                      latitude: location.latitude,
                                      longitude: location.longitude,
                                      timeZone: location.timeZone,
                                      method: settings.method)
        for prayer in Prayer.ordered {
            if let time = today[prayer], time > now {
                return NextPrayer(prayer: prayer, date: time, timeZone: location.timeZone, locationLabel: location.label)
            }
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now) {
            let times = PrayerTimes.times(on: tomorrow,
                                          latitude: location.latitude,
                                          longitude: location.longitude,
                                          timeZone: location.timeZone,
                                          method: settings.method)
            if let fajr = times[.fajr] {
                return NextPrayer(prayer: .fajr, date: fajr, timeZone: location.timeZone, locationLabel: location.label)
            }
        }
        return nil
    }

    private func checkPrayers(at now: Date = DebugClock.now) {
        guard !triggersDisabled else { return }
        guard !OverlayController.shared.isVisible else { return }
        guard let location = settings.resolvedLocation else { return }

        let times = PrayerTimes.times(on: now,
                                      latitude: location.latitude,
                                      longitude: location.longitude,
                                      timeZone: location.timeZone,
                                      method: settings.method)
        guard !times.isEmpty else { return }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = location.timeZone
        let dayKey = Self.dayKey(now, calendar: calendar)

        // Catch-up: every prayer due today (since midnight) that is not yet acknowledged.
        let due = Prayer.ordered.compactMap { prayer -> DuePrayer? in
            guard let time = times[prayer], time <= now else { return nil }
            guard !PrayerShownStore.isAcknowledged(prayer, on: dayKey) else { return nil }
            return DuePrayer(prayer: prayer, time: time)
        }
        guard !due.isEmpty else { return }

        OverlayController.shared.show(entries: due, timeZone: location.timeZone, preview: false) { entries in
            entries.forEach { PrayerShownStore.markAcknowledged($0.prayer, on: dayKey, at: $0.time) }
        }
    }

    static func dayKey(_ date: Date, calendar: Calendar) -> String {
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0)
    }
}

enum PrayerShownStore {
    private static let key = "shownPrayers"
    private static let defaults = UserDefaults.standard

    private static func storageKey(_ prayer: Prayer, day: String) -> String {
        "\(day):\(prayer.rawValue)"
    }

    static func isAcknowledged(_ prayer: Prayer, on day: String) -> Bool {
        let stored = defaults.dictionary(forKey: key) as? [String: Double] ?? [:]
        return stored[storageKey(prayer, day: day)] != nil
    }

    static func markAcknowledged(_ prayer: Prayer, on day: String, at date: Date) {
        var stored = defaults.dictionary(forKey: key) as? [String: Double] ?? [:]
        stored[storageKey(prayer, day: day)] = date.timeIntervalSince1970
        // Prune entries older than three days.
        let cutoff = Date().addingTimeInterval(-3 * 24 * 3600).timeIntervalSince1970
        stored = stored.filter { $0.value >= cutoff }
        defaults.set(stored, forKey: key)
    }
}

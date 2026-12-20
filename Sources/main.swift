import AppKit
import ServiceManagement
import UserNotifications

/// Look Out — a menu bar app that reminds you to look out of the window every 20 minutes.
final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, UNUserNotificationCenterDelegate {
    private let interval: TimeInterval = 20 * 60

    private var statusItem: NSStatusItem!
    private var ticker: Timer?
    private var nextFire = Date()
    private var isPaused = false

    private let countdownItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let pauseItem = NSMenuItem(title: "Pause", action: #selector(togglePause), keyEquivalent: "p")
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")

    private let messages = [
        "Time to look out of the window 👀",
        "Look at something far away for 20 seconds.",
        "Give your eyes a break: look outside.",
        "What's the sky doing right now? Go check.",
        "Rest your eyes: find the farthest thing you can see.",
    ]

    func applicationDidFinishLaunching(_ notification: Notification) {
        setUpNotifications()
        setUpMenu()
        restart()

        // Ticking every few seconds against a target date (instead of one long timer)
        // keeps the schedule correct across sleep/wake.
        ticker = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.tick()
        }
        ticker?.tolerance = 2

        NSWorkspace.shared.notificationCenter.addObserver(
            self, selector: #selector(didWake), name: NSWorkspace.didWakeNotification, object: nil)
    }

    // MARK: - Scheduling

    private func restart() {
        nextFire = Date().addingTimeInterval(interval)
        updateCountdown()
    }

    private func tick() {
        guard !isPaused else { return }
        if Date() >= nextFire {
            sendReminder()
            restart()
        }
    }

    @objc private func didWake() {
        // After the Mac wakes up, start a fresh 20 minutes rather than firing immediately.
        if !isPaused { restart() }
    }

    // MARK: - Notifications

    private func setUpNotifications() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        center.requestAuthorization(options: [.alert, .sound]) { granted, error in
            if let error { NSLog("Notification authorization error: \(error)") }
            if !granted { NSLog("Notifications not permitted") }
        }
    }

    private func sendReminder() {
        let content = UNMutableNotificationContent()
        content.title = "Look Out"
        content.body = messages.randomElement()!
        content.sound = .default

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if let error { NSLog("Failed to deliver notification: \(error)") }
        }
    }

    // Show the banner even if the app is considered frontmost.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    // Clicking the notification opens a 20-second countdown window.
    func userNotificationCenter(_ center: UNUserNotificationCenter,
                                didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            DispatchQueue.main.async { self.showCountdown() }
        }
        completionHandler()
    }

    // MARK: - Countdown window

    private var countdown: CountdownWindow?

    private func showCountdown() {
        countdown?.dismiss()
        let window = CountdownWindow(seconds: 20)
        window.onFinish = { [weak self, weak window] in
            if self?.countdown === window { self?.countdown = nil }
        }
        countdown = window
        window.present()
    }

    // MARK: - Menu

    private func setUpMenu() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Look Out")
            button.image?.isTemplate = true
        }

        let menu = NSMenu()
        menu.delegate = self
        countdownItem.isEnabled = false
        menu.addItem(countdownItem)
        menu.addItem(.separator())

        let nowItem = NSMenuItem(title: "Remind Me Now", action: #selector(remindNow), keyEquivalent: "r")
        let resetItem = NSMenuItem(title: "Reset Timer", action: #selector(resetTimer), keyEquivalent: "")
        for item in [nowItem, resetItem, pauseItem, loginItem] { item.target = self }

        menu.addItem(nowItem)
        menu.addItem(resetItem)
        menu.addItem(pauseItem)
        menu.addItem(.separator())
        menu.addItem(loginItem)
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Look Out", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu
    }

    func menuWillOpen(_ menu: NSMenu) {
        updateCountdown()
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    private func updateCountdown() {
        if isPaused {
            countdownItem.title = "Paused"
            pauseItem.title = "Resume"
            statusItem?.button?.image = NSImage(systemSymbolName: "eye.slash", accessibilityDescription: "Look Out (paused)")
        } else {
            let remaining = max(0, Int(nextFire.timeIntervalSinceNow.rounded()))
            countdownItem.title = String(format: "Next reminder in %d:%02d", remaining / 60, remaining % 60)
            pauseItem.title = "Pause"
            statusItem?.button?.image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Look Out")
        }
        statusItem?.button?.image?.isTemplate = true
    }

    @objc private func remindNow() {
        sendReminder()
        if !isPaused { restart() }
    }

    @objc private func resetTimer() {
        restart()
    }

    @objc private func togglePause() {
        isPaused.toggle()
        if !isPaused { restart() } else { updateCountdown() }
    }

    @objc private func toggleLaunchAtLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                try service.register()
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "Couldn't change Launch at Login"
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
        loginItem.state = service.status == .enabled ? .on : .off
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory) // menu bar only, no Dock icon
app.run()

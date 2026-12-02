import SwiftUI
import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let appState = AppState()
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var mainWindow: NSWindow?
    private var globalClickMonitor: Any?
    private var isClosingPopover = false
    private var forceQuitRequested = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        setupMenuBar()

        if !appState.store.startMinimized {
            openMainWindow()
        } else {
            NSApp.setActivationPolicy(.accessory)
        }
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()
        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)

        let appMenu = NSMenu()
        appMenu.addItem(NSMenuItem(title: "About Equinox", action: #selector(openAboutFromMenu), keyEquivalent: ""))
        appMenu.addItem(NSMenuItem.separator())
        appMenu.addItem(NSMenuItem(title: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w"))
        appMenu.addItem(NSMenuItem(title: "Quit Equinox", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        appMenuItem.submenu = appMenu

        NSApp.mainMenu = mainMenu
    }

    @objc private func openAboutFromMenu() {
        appState.selectedMainTab = "About"
        openMainWindow()
    }

    private func setupMenuBar() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "slider.vertical.3", accessibilityDescription: "Equinox Equalizer")
            button.action = #selector(togglePopover(_:))
            button.target = self
        }
        statusItem = item

        let pop = NSPopover()
        pop.behavior = .applicationDefined
        pop.animates = false
        pop.delegate = self
        pop.contentViewController = NSHostingController(
            rootView: MenuBarPopoverView(
                appState: appState,
                onOpenMainWindow: { [weak self] tab in
                    self?.appState.selectedMainTab = tab
                    self?.closePopover()
                    self?.openMainWindow()
                },
                onQuit: { [weak self] in
                    self?.forceQuitRequested = true
                    self?.appState.engine.stop()
                    NSApp.terminate(nil)
                }
            )
        )
        popover = pop
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        if let win = mainWindow, win.isVisible {
            closePopover()
            if win.isMiniaturized {
                win.deminiaturize(nil)
            }
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        guard let button = statusItem?.button, let pop = popover else { return }
        if pop.isShown || isClosingPopover {
            closePopover()
        } else {
            NSApp.activate(ignoringOtherApps: true)
            appState.beginMetering()
            pop.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            if let popWindow = pop.contentViewController?.view.window {
                popWindow.alphaValue = 0.0
                popWindow.makeKey()
                NSAnimationContext.runAnimationGroup { ctx in
                    ctx.duration = 0.14
                    ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                    popWindow.animator().alphaValue = 1.0
                }
            }
            installGlobalClickMonitor()
        }
    }

    private func closePopover() {
        removeGlobalClickMonitor()
        guard let pop = popover, pop.isShown, !isClosingPopover else { return }
        isClosingPopover = true
        if let popWindow = pop.contentViewController?.view.window {
            NSAnimationContext.runAnimationGroup({ ctx in
                ctx.duration = 0.12
                ctx.timingFunction = CAMediaTimingFunction(name: .easeIn)
                popWindow.animator().alphaValue = 0.0
            }, completionHandler: { [weak self] in
                Task { @MainActor [weak self] in
                    self?.popover?.performClose(nil)
                    self?.popover?.contentViewController?.view.window?.alphaValue = 1.0
                    self?.isClosingPopover = false
                }
            })
        } else {
            pop.performClose(nil)
            isClosingPopover = false
        }
    }

    private func installGlobalClickMonitor() {
        removeGlobalClickMonitor()
        globalClickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.closePopover()
            }
        }
    }

    private func removeGlobalClickMonitor() {
        if let monitor = globalClickMonitor {
            NSEvent.removeMonitor(monitor)
            globalClickMonitor = nil
        }
    }

    func openMainWindow() {
        NSApp.setActivationPolicy(.regular)
        appState.beginMetering()
        if let win = mainWindow {
            win.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let hosting = NSHostingController(rootView: MainWindowView(appState: appState))
        let win = NSWindow(contentViewController: hosting)
        win.title = "Equinox"
        win.titlebarAppearsTransparent = true
        win.toolbarStyle = .unified
        win.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
        win.setContentSize(NSSize(width: 820, height: 620))
        win.center()
        win.isReleasedWhenClosed = false
        win.delegate = self
        mainWindow = win
        win.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if forceQuitRequested || mainWindow?.isVisible != true {
            return .terminateNow
        }

        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "Quit Equinox?"
        alert.informativeText = "Closing the window keeps Equinox running in your menu bar so your EQ and sound effects stay active. Quitting completely will stop audio processing."
        alert.addButton(withTitle: "Close Window")
        alert.addButton(withTitle: "Quit Completely")
        alert.addButton(withTitle: "Cancel")

        let response = alert.runModal()
        switch response {
        case .alertFirstButtonReturn:
            mainWindow?.close()
            return .terminateCancel
        case .alertSecondButtonReturn:
            return .terminateNow
        default:
            return .terminateCancel
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        appState.engine.stop()
    }
}

extension AppDelegate: NSPopoverDelegate {
    func popoverDidClose(_ notification: Notification) {
        removeGlobalClickMonitor()
        if mainWindow?.isVisible != true {
            appState.forceStopMetering()
        }
    }
}

extension AppDelegate: NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {
        // Return to menu-bar-only accessory mode when main window is closed
        NSApp.setActivationPolicy(.accessory)
        if popover?.isShown != true {
            appState.forceStopMetering()
        }
    }
}

@main
enum EquinoxMain {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
    }
}

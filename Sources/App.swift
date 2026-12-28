import SwiftUI
import AppKit
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let startAction = UNNotificationAction(identifier: "START", title: "Empezar pausa", options: [.foreground])
        let snoozeAction = UNNotificationAction(identifier: "SNOOZE", title: "Posponer 10 min", options: [])
        let skipAction = UNNotificationAction(identifier: "SKIP", title: "Saltar pausa", options: [])
        center.setNotificationCategories([UNNotificationCategory(identifier: "PAUSA",
                                                                 actions: [startAction, snoozeAction, skipAction],
                                                                 intentIdentifiers: [], options: [])])
        // El permiso se pide en la bienvenida, con contexto (H10). Aquí solo se consulta el estado.
        Task { @MainActor in AppModel.shared.refreshNotificationStatus() }
        // Mira cada hora si ya pasó un día desde la última búsqueda.
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 10_000_000_000)
            while !Task.isCancelled {
                if AppModel.shared.settings.checksUpdates { Updater.shared.checkQuietly() }
                try? await Task.sleep(nanoseconds: 3_600_000_000_000)
            }
        }
        // Tras la bienvenida, la app arranca en segundo plano: solo en la barra de menú.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            Task { @MainActor in
                let m = AppModel.shared
                guard m.onboarded, m.session == nil, m.phase != .due else { return }
                NSApp.windows.first(where: { $0.title == "Pausa activa" })?.close()
                m.applyDockPolicy(windowOpen: false)
            }
        }
    }

    // Mantener la app viva en la barra de menú al cerrar la ventana
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag { Task { @MainActor in AppModel.shared.showWindow() } }
        return true
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let action = response.actionIdentifier
        Task { @MainActor in
            let m = AppModel.shared
            switch action {
            case "SNOOZE": m.snooze(10)
            case "SKIP": m.skip()
            case "START": m.start(); m.showWindow()
            default: m.showWindow()
            }
        }
        completionHandler()
    }
}

@main
struct PausaActivaApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var model = AppModel.shared

    var body: some Scene {
        Window("Pausa activa", id: "main") {
            MainView()
                .environmentObject(model)
                .frame(minWidth: 760, maxWidth: .infinity, minHeight: 560, maxHeight: .infinity)
        }
        .defaultSize(width: 980, height: 700)
        .commands { PausaCommands(m: model) }

        MenuBarExtra {
            PanelView().environmentObject(model)
        } label: {
            MenuLabel().environmentObject(model)
        }
        .menuBarExtraStyle(.window)
    }
}

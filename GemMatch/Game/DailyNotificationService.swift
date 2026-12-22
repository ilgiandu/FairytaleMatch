import Foundation
import Observation
import UserNotifications

@Observable
@MainActor
final class DailyNotificationService {
    static let shared = DailyNotificationService()

    private let enabledKey = "gemmatch.daily.notificationsEnabled"
    private let requestID = "gemmatch.daily.reminder"

    private(set) var authorizationStatus: UNAuthorizationStatus = .notDetermined
    private var isUpdatingEnabled = false

    var isEnabled: Bool {
        didSet {
            guard !isUpdatingEnabled else { return }
            UserDefaults.standard.set(isEnabled, forKey: enabledKey)
            if isEnabled {
                Task { await enableReminders() }
            } else {
                cancelReminders()
            }
        }
    }

    private init() {
        if UserDefaults.standard.object(forKey: enabledKey) == nil {
            isEnabled = true
        } else {
            isEnabled = UserDefaults.standard.bool(forKey: enabledKey)
        }
        Task { await refreshAuthorizationStatus() }
    }

    func refreshAuthorizationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        authorizationStatus = settings.authorizationStatus
    }

    @discardableResult
    func enableReminders() async -> Bool {
        let center = UNUserNotificationCenter.current()
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .sound, .badge])
            await refreshAuthorizationStatus()
            if !granted {
                setEnabledSilently(false)
                return false
            }
            setEnabledSilently(true)
            scheduleDailyReminder()
            return true
        } catch {
            await refreshAuthorizationStatus()
            setEnabledSilently(false)
            return false
        }
    }

    func scheduleDailyReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [requestID])

        guard isEnabled else { return }

        var date = DateComponents()
        date.hour = DailyChallenge.reminderHour
        date.minute = 0

        let content = UNMutableNotificationContent()
        content.title = L10n.tr("daily.notification.title")
        content.body = L10n.tr("daily.notification.body")
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: date, repeats: true)
        let request = UNNotificationRequest(identifier: requestID, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelReminders() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [requestID])
    }

    /// Call on launch / becoming active so schedule stays fresh after language changes.
    func rescheduleIfNeeded() {
        guard isEnabled else { return }
        Task {
            await refreshAuthorizationStatus()
            if authorizationStatus == .authorized || authorizationStatus == .provisional {
                scheduleDailyReminder()
            }
        }
    }

    private func setEnabledSilently(_ value: Bool) {
        isUpdatingEnabled = true
        isEnabled = value
        UserDefaults.standard.set(value, forKey: enabledKey)
        isUpdatingEnabled = false
    }
}

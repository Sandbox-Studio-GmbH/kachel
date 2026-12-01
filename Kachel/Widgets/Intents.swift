import AppIntents
import EventKit
import SwiftUI
import WidgetKit

extension KachelStyle: AppEnum {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Stil"
    static let caseDisplayRepresentations: [KachelStyle: DisplayRepresentation] = [
        .dusk: "Dusk",
        .aurora: "Aurora",
        .paper: "Paper",
        .bauhaus: "Bauhaus",
        .phosphor: "Phosphor",
    ]
}

/// Hakt eine Erinnerung direkt im Widget ab.
struct ToggleReminderIntent: AppIntent {
    static let title: LocalizedStringResource = "Erinnerung abhaken"
    static let isDiscoverable = false

    @Parameter(title: "Erinnerung", default: "") var reminderID: String

    init() {}
    init(reminderID: String) { self.reminderID = reminderID }

    func perform() async throws -> some IntentResult {
        if let reminder = EventData.store.calendarItem(withIdentifier: reminderID) as? EKReminder {
            reminder.isCompleted.toggle()
            try EventData.store.save(reminder, commit: true)
        }
        WidgetCenter.shared.reloadTimelines(ofKind: "KachelReminders")
        return .result()
    }
}


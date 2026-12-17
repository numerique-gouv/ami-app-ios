//
//  SettingsViewModel.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 27/02/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

@MainActor
@Observable
final class SettingsViewModel: NSObject {
    typealias NotificationsSettingDidChangeAction = (Bool) -> Void

    private let notificationManager: NotificationManager
    private let notificationsSettingDidChangeAction: NotificationsSettingDidChangeAction?
    private let analyticsTracker: any AnalyticsTracker

    var isNotificationsActive = false
    var isAutoUpdated = false

    init(notificationManager: NotificationManager,
         analyticsTracker: any AnalyticsTracker,
         notificationsSettingDidChangeAction: NotificationsSettingDidChangeAction? = nil) {
        self.notificationManager = notificationManager
        self.analyticsTracker = analyticsTracker
        self.notificationsSettingDidChangeAction = notificationsSettingDidChangeAction
    }

    func updateNotificationAuthorizationStatus(autoUpdate: Bool) async {
        let notificationsActiveNewValue = await NotificationStatus.isEnabled()
        if notificationsActiveNewValue != isNotificationsActive {
            isAutoUpdated = autoUpdate
        }
        isNotificationsActive = notificationsActiveNewValue
        notificationsSettingDidChangeAction?(notificationsActiveNewValue)
    }

    func toggleNotificationPermissions(allowNotifications: Bool) {
        guard !isAutoUpdated else {
            isAutoUpdated = false
            return
        }
        switch allowNotifications {
        case true: NotificationStatus.requestPermission()
        case false: NotificationStatus.resetAuthorization()
        }
    }

    // MARK: - Analytics

    func trackAnalyticsScreenAccess() {
        analyticsTracker.track(.notificationSettingsAppeared)
    }
}

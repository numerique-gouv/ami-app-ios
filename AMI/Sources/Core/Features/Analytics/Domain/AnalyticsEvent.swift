//
//  AnalyticsEvent.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 16/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

enum AnalyticsEvent: Sendable {
    // AnalyticsEvent associated values are:
    // - action: String
    // - name: String?
    // - value: String?
    case homeScreenAppeared
    case serviceScreenAppeared
    case notificationSettingsAppeared
    case trustedServiceLaunched
    case untrustedServiceLaunched
}

extension AnalyticsEvent {
    var screenName: String {
        switch self {
        case .homeScreenAppeared: "Home"
        case .serviceScreenAppeared: "Service"
        case .notificationSettingsAppeared: "Settings"
        case .trustedServiceLaunched: "trustedService"
        case .untrustedServiceLaunched: "untrustedService"
        }
    }
}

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
    case homePageDisplayed
    case serviceLaunched
}

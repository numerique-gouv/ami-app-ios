//
//  MatomoAnalyticsTracker.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 16/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import MatomoTracker

struct MatomoAnalyticsTracker {
    private let matomoTracker: MatomoTracker

    init(siteID: String, baseURL: URL) {
        // Used default generated Matomo iOS SDK user-agent.
        // Like `Darwin/25.6.0 (iPhone15,4; iOS 26.0.1) MatomoTrackerSDK/7.9.0 AMI-Staging/0.7.0`
        matomoTracker = MatomoTracker(siteID: siteID,
                                      baseURL: baseURL)

        // No opt-in required.
        matomoTracker.isOptedOut = false
    }
}

extension MatomoAnalyticsTracker: AnalyticsTracker {
    func track(_ event: AnalyticsEvent) {
        matomoTracker.track(view: [event.screenName])
    }
}

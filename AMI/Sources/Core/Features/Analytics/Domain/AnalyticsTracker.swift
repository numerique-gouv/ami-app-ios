//
//  AnalyticsTracker.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 16/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated protocol AnalyticsTracker {
    func track(_ event: AnalyticsEvent)
}

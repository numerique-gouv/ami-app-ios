//
//  DelayedValueUntrackedProcedureRepository.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 10/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// `UntrackedProcedureRepository` stub returning a fixed value after a
/// fixed delay.
///
/// Used by previews (a delayed `true` so the banner appears once the
/// view is on screen) and by unit tests (`.zero` for immediate,
/// deterministic values).
struct DelayedValueUntrackedProcedureRepository {
    private let delay: Duration
    private let value: Bool

    init(delay: Duration, value: Bool) {
        self.delay = delay
        self.value = value
    }
}

extension DelayedValueUntrackedProcedureRepository: UntrackedProcedureRepository {
    /// Waits `delay` (a cancelled sleep returns `value` immediately) and returns the fixed `value`.
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try? await Task.sleep(for: delay)
        return value
    }
}

//
//  DelayedValueUntrackedProcedureRepository.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 10/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct DelayedValueUntrackedProcedureRepository {
    private let delay: Duration
    private let value: Bool

    init(delay: Duration, value: Bool) {
        self.delay = delay
        self.value = value
    }
}

extension DelayedValueUntrackedProcedureRepository: UntrackedProcedureRepository {
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try? await Task.sleep(for: delay)
        return value
    }
}

//
//  DelayedTrueUntrackedProcedureRepository.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 10/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

struct DelayedTrueUntrackedProcedureRepository {
    private let delay: Duration

    init(delay: Duration) {
        self.delay = delay
    }
}

extension DelayedTrueUntrackedProcedureRepository: UntrackedProcedureRepository {
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try? await Task.sleep(for: delay)
        return true
    }
}

//
//  UntrackedProcedureFeature.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

nonisolated struct UntrackedProcedureFeature: Sendable {
    private let useCase: CheckUntrackedProcedureUseCase

    init(url: URL, session: URLSession) {
        let dataSource = HTTPUntrackedProcedureDataSource(url: url, session: session)
        let repository = CachingUntrackedProcedureRepository(dataSource: dataSource)
        useCase = CheckUntrackedProcedureUseCase(repository: repository)
    }

    func isUntracked(for url: URL) async -> Bool {
        do {
            return try await useCase.isUntracked(for: url)
        } catch {
            return false
        }
    }
}

//
//  CachingUntrackedProcedureRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

final actor CachingUntrackedProcedureRepository {
    private let dataSource: any UntrackedProcedureDataSource
    private var catalog: [UntrackedProcedure]?
    private var loadTask: Task<[UntrackedProcedure], Error>?

    init(dataSource: UntrackedProcedureDataSource) {
        self.dataSource = dataSource
    }

    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        do {
            return try await ensureCatalogIsLoaded().contains { $0 == url }
        } catch {
            throw UntrackedProcedureError.catalogNotLoaded
        }
    }

    private func ensureCatalogIsLoaded() async throws(UntrackedProcedureError) -> [UntrackedProcedure] {
        if let catalog {
            return catalog
        }
        return try await fetchUntrackedProcedures()
    }

    private func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> [UntrackedProcedure] {
        if let loadTask {
            return try await awaitLoad(of: loadTask)
        }

        let loadTask = Task {
            let dtos = try await dataSource.fetchUntrackedProcedures()
            let mappedCatalog = Self.map(dtos)
            catalog = mappedCatalog
            return mappedCatalog
        }

        self.loadTask = loadTask

        defer {
            self.loadTask = nil
        }

        return try await awaitLoad(of: loadTask)
    }

    /// Awaits a shared load task, re-throwing `UntrackedProcedureError`s as-is and wrapping any other error.
    /// Method needed to have a Task throwing a typed error (and not a generic `Error`).
    private func awaitLoad(of task: Task<[UntrackedProcedure], Error>) async throws(UntrackedProcedureError) -> [UntrackedProcedure] {
        do {
            return try await task.value
        } catch let error as UntrackedProcedureError {
            throw error
        } catch {
            throw .unableToFetch(error)
        }
    }

    private static func map(_ dtos: UntrackedProcedureDTO) -> [UntrackedProcedure] {
        dtos.serviceUrlsWithoutFollowup.compactMap(\.self)
    }
}

extension CachingUntrackedProcedureRepository: UntrackedProcedureRepository {}

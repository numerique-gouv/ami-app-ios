//
//  CachingUntrackedProcedureRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 09/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Caches the untracked-procedures catalog for the lifetime of this
/// instance.
///
/// The catalog is fetched at most once: the first `isUntracked(for:)`
/// call triggers the load, concurrent callers share the in-flight load
/// task, and later calls read the cache. A failed load is *not* cached:
/// the next call retries the fetch.
final actor CachingUntrackedProcedureRepository {
    private let dataSource: any UntrackedProcedureDataSource
    private var catalog: [UntrackedProcedure]?
    private var loadTask: Task<[UntrackedProcedure], Error>?

    init(dataSource: any UntrackedProcedureDataSource) {
        self.dataSource = dataSource
    }

    /// Returns `true` if `url` is one of the catalog's service URLs, using exact `URL` equality (no suffix, query, or prefix matching).
    func isUntracked(for url: URL) async throws(UntrackedProcedureError) -> Bool {
        try await ensureCatalogIsLoaded().contains { $0 == url }
    }

    /// Fetch the catalog if needed.
    /// An empty catalog is a valid loaded value.
    private func ensureCatalogIsLoaded() async throws(UntrackedProcedureError) -> [UntrackedProcedure] {
        if let catalog {
            return catalog
        }
        return try await fetchUntrackedProcedures()
    }

    /// Fetches the catalog, sharing a single in-flight load task between concurrent callers.
    /// The task reference is cleared on completion; a failure is not cached, so a later call retries.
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

    /// Maps the DTO to domain entities (catalog URLs).
    private static func map(_ dtos: UntrackedProcedureDTO) -> [UntrackedProcedure] {
        dtos.serviceUrlsWithoutFollowup.compactMap(\.self)
    }
}

/// Conformance to the domain `UntrackedProcedureRepository` role.
///
/// Declared in a separate extension, not on the actor definition line:
/// because of a bug in Swift 6.3 compiler in Release mode
/// (`SWIFT_COMPILATION_MODE = wholemodule`), an actor that declares
/// conformance on its definition line to a protocol explicitly marked
/// `nonisolated` emits spurious diagnostics under whole-module
/// optimization.
extension CachingUntrackedProcedureRepository: UntrackedProcedureRepository {}

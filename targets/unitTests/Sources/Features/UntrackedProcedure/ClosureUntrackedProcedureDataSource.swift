//
//  ClosureUntrackedProcedureDataSource.swift
//
//  In-memory test double for `UntrackedProcedureDataSource`: the host
//  decides the DTO (or error) returned and can count catalog fetches.
//

import Foundation

@testable import AMI_Staging

/// `UntrackedProcedureDataSource` backed by a closure supplied by the host.
///
/// In-memory test double: the host decides the DTO (or error) to return and
/// can observe how many times the catalog is fetched.
struct ClosureUntrackedProcedureDataSource: UntrackedProcedureDataSource, Sendable {
    typealias CatalogProvider = @MainActor @Sendable () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO

    private let catalogProvider: CatalogProvider

    init(catalogProvider: @escaping CatalogProvider) {
        self.catalogProvider = catalogProvider
    }

    func fetchUntrackedProcedures() async throws(UntrackedProcedureError) -> UntrackedProcedureDTO {
        try await catalogProvider()
    }
}

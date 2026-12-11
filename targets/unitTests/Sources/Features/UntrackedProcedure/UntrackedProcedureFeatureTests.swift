//
//  UntrackedProcedureFeatureTests.swift
//
//  End-to-end tests through `UntrackedProcedureFeature`, the feature's
//  public entry point: value passthrough, error propagation, and the full
//  data source -> repository -> use case -> feature chain.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing

@testable import AMI_Staging

/// Deterministic error for value-based `#expect(throws:)` assertions.
private struct TestError: Error, Equatable {
    let message: String
}

@Suite("UntrackedProcedureFeature")
struct UntrackedProcedureFeatureTests {
    private let tracked = URL(string: "https://untracked.example.fr/forme-00")!
    private let clean = URL(string: "https://clean.example.fr/forme-01")!

    private func delayedFeature(_ value: Bool) -> UntrackedProcedureFeature {
        UntrackedProcedureFeature(
            repository: DelayedValueUntrackedProcedureRepository(delay: .zero, value: value)
        )
    }

    @Test func reportsUntrackedURL() async throws {
        let feature = delayedFeature(true)
        #expect(try await feature.isUntracked(for: tracked))
    }

    @Test func reportsCleanURL() async throws {
        let feature = delayedFeature(false)
        #expect(try await feature.isUntracked(for: clean) == false)
    }

    @Test func repositoryErrorPropagates() async {
        let error = UntrackedProcedureError.unableToFetch(TestError(message: "network down"))
        let feature = UntrackedProcedureFeature(
            repository: CachingUntrackedProcedureRepository(
                dataSource: ClosureUntrackedProcedureDataSource(
                    catalogProvider: { () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO in
                        throw error
                    }
                )
            )
        )

        await #expect(throws: error) {
            _ = try await feature.isUntracked(for: tracked)
        }
    }

    @Test func fullChainResolvesAgainstCatalog() async throws {
        // HTTP data source is replaced by a closure double; everything else
        // (caching repository, use case, feature) is the real code.
        let feature = UntrackedProcedureFeature(
            repository: CachingUntrackedProcedureRepository(
                dataSource: ClosureUntrackedProcedureDataSource(
                    catalogProvider: {
                        UntrackedProcedureDTO(serviceUrlsWithoutFollowup: [tracked])
                    }
                )
            )
        )

        #expect(try await feature.isUntracked(for: tracked))
        #expect(try await feature.isUntracked(for: clean) == false)
    }
}

// swiftformat:enable all
// swiftlint:enable all

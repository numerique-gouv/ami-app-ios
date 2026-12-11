//
//  CachingUntrackedProcedureRepositoryTests.swift
//
//  Tests the caching repository: lookup semantics, catalog caching,
//  concurrent load deduplication, and typed error propagation.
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

@Suite("CachingUntrackedProcedureRepository — lookup")
struct LookupTests {
    private let target = URL(string: "https://untracked.example.fr/forme-00")!
    private let other = URL(string: "https://untracked.example.fr/forme-01")!

    private func repository(with urls: [URL]) -> CachingUntrackedProcedureRepository {
        CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: { UntrackedProcedureDTO(serviceUrlsWithoutFollowup: urls) }
            )
        )
    }

    @Test func urlInCatalogIsUntracked() async throws {
        let repo = repository(with: [target, other])
        #expect(try await repo.isUntracked(for: target))
    }

    @Test func urlOutOfCatalogIsNotUntracked() async throws {
        let repo = repository(with: [other])
        #expect(try await repo.isUntracked(for: target) == false)
    }

    @Test func emptyCatalogIsNotUntracked() async throws {
        let repo = repository(with: [])
        #expect(try await repo.isUntracked(for: target) == false)
    }

    @Test func matchingIsExactURLEquality() async throws {
        // `isUntracked` uses `==` on the URL: no suffix, no query, no prefix bleed.
        let repo = repository(with: [target])

        #expect(try await repo.isUntracked(
            for: URL(string: "https://untracked.example.fr/forme-00/")!
        ) == false)
        #expect(try await repo.isUntracked(
            for: URL(string: "http://untracked.example.fr/forme-00/")!
        ) == false)
        #expect(try await repo.isUntracked(
            for: URL(string: "https://untracked.example.fr/forme-00?utm_source=x")!
        ) == false)
        #expect(try await repo.isUntracked(
            for: URL(string: "https://untracked.example.fr/forme-000")!
        ) == false)
    }
}

@Suite("CachingUntrackedProcedureRepository — caching")
@MainActor
struct CachingTests {
    private let target = URL(string: "https://untracked.example.fr/forme-00")!

    @Test func catalogIsFetchedOnlyOnceAcrossLookups() async throws {
        var calls = 0
        let repo = CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: {
                    calls += 1
                    return UntrackedProcedureDTO(serviceUrlsWithoutFollowup: [target])
                }
            )
        )

        _ = try await repo.isUntracked(for: target)
        _ = try await repo.isUntracked(for: target)
        _ = try await repo.isUntracked(for: target)

        #expect(calls == 1)
    }

    @Test func concurrentLookupsShareASingleLoad() async throws {
        var calls = 0
        let repo = CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: {
                    calls += 1
                    return UntrackedProcedureDTO(serviceUrlsWithoutFollowup: [target])
                }
            )
        )

        var results: [Bool] = []
        try await withThrowingTaskGroup(of: Bool.self) { group in
            for _ in 0..<8 {
                group.addTask { try await repo.isUntracked(for: target) }
            }
            for try await result in group {
                results.append(result)
            }
        }

        #expect(results.count == 8)
        #expect(results.allSatisfy { $0 })
        #expect(calls == 1)
    }

    @Test func failureIsNotCached() async throws {
        // First call fails, second recovers: a failed load must not be
        // cached, so a later lookup can heal the catalog.
        var attempt = 0
        let failure = UntrackedProcedureError.invalidPayload(TestError(message: "transient"))
        let repo = CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: { () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO in
                    attempt += 1
                    if attempt == 1 { throw failure }
                    return UntrackedProcedureDTO(serviceUrlsWithoutFollowup: [target])
                }
            )
        )

        await #expect(throws: failure) {
            _ = try await repo.isUntracked(for: target)
        }

        #expect(try await repo.isUntracked(for: target))
        #expect(attempt == 2)
    }
}

@Suite("CachingUntrackedProcedureRepository — error propagation")
struct ErrorPropagationTests {
    private let target = URL(string: "https://untracked.example.fr/forme-00")!

    private func failingRepository(_ error: UntrackedProcedureError) -> CachingUntrackedProcedureRepository {
        CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: { () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO in
                    throw error
                }
            )
        )
    }

    @Test func invalidPayloadErrorIsPropagatedVerbatim() async {
        let error = UntrackedProcedureError.invalidPayload(TestError(message: "bad json"))
        await #expect(throws: error) {
            _ = try await failingRepository(error).isUntracked(for: target)
        }
    }

    @Test func unableToFetchErrorIsPropagatedVerbatim() async {
        let error = UntrackedProcedureError.unableToFetch(TestError(message: "network down"))
        await #expect(throws: error) {
            _ = try await failingRepository(error).isUntracked(for: target)
        }
    }
}

// swiftformat:enable all
// swiftlint:enable all

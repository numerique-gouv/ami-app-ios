//
//  UntrackedProcedureDomainTests.swift
//
//  Data/domain tests: DTO decoding, the delayed-value repository, and the
//  `CheckUntrackedProcedureUseCase` passthrough contract.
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

@Suite("UntrackedProcedureDTO")
struct UntrackedProcedureDTOTests {
    @Test func decodesValidPayload() throws {
        let json = #"{"service_urls_without_followup": ["https://untracked.example.fr/forme-00", "https://untracked.example.fr/forme-01"]}"#
        let dto = try JSONDecoder().decode(UntrackedProcedureDTO.self, from: Data(json.utf8))

        #expect(dto.serviceUrlsWithoutFollowup == [
            URL(string: "https://untracked.example.fr/forme-00")!,
            URL(string: "https://untracked.example.fr/forme-01")!,
        ])
    }

    @Test func decodesEmptyCatalog() throws {
        let json = #"{"service_urls_without_followup": []}"#
        let dto = try JSONDecoder().decode(UntrackedProcedureDTO.self, from: Data(json.utf8))

        #expect(dto.serviceUrlsWithoutFollowup.isEmpty)
    }

    @Test func missingKeyFailsDecoding() {
        let json = #"{ "service_urls": [] }"#
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(UntrackedProcedureDTO.self, from: Data(json.utf8))
        }
    }

    @Test func invalidURLEntryFailsDecoding() {
        let json = #"{"service_urls_without_followup": ["https://domain with spaces"]}"#
        #expect(throws: DecodingError.self) {
            _ = try JSONDecoder().decode(UntrackedProcedureDTO.self, from: Data(json.utf8))
        }
    }
}

@Suite("DelayedValueUntrackedProcedureRepository")
struct DelayedValueRepositoryTests {
    private let url = URL(string: "https://untracked.example.fr/forme-00")!

    @Test func returnsConfiguredValue() async throws {
        let yes = DelayedValueUntrackedProcedureRepository(delay: .zero, value: true)
        let no = DelayedValueUntrackedProcedureRepository(delay: .zero, value: false)

        #expect(try await yes.isUntracked(for: url))
        #expect(try await no.isUntracked(for: url) == false)
    }

    @Test func appliesConfiguredDelay() async throws {
        let clock = ContinuousClock()
        let start = clock.now

        let repo = DelayedValueUntrackedProcedureRepository(delay: .milliseconds(80), value: true)
        #expect(try await repo.isUntracked(for: url))

        // Loose bound to avoid CI flakes.
        #expect(clock.now - start >= .milliseconds(60))
    }
}

@Suite("CheckUntrackedProcedureUseCase")
struct CheckUntrackedProcedureUseCaseTests {
    private let url = URL(string: "https://untracked.example.fr/forme-00")!

    @Test func forwardsRepositoryResult() async throws {
        let yes: any Sendable & UntrackedProcedureRepository =
            DelayedValueUntrackedProcedureRepository(delay: .zero, value: true)
        #expect(try await CheckUntrackedProcedureUseCase(repository: yes).isUntracked(for: url))

        let no: any Sendable & UntrackedProcedureRepository =
            DelayedValueUntrackedProcedureRepository(delay: .zero, value: false)
        #expect(try await CheckUntrackedProcedureUseCase(repository: no).isUntracked(for: url) == false)
    }

    @Test func repositoryErrorPropagates() async {
        // The use case must throw (not swallow); degrading to `false` via
        // `try?` is the *caller's* decision.
        let error = UntrackedProcedureError.invalidPayload(TestError(message: "boom"))
        let repository: any Sendable & UntrackedProcedureRepository = CachingUntrackedProcedureRepository(
            dataSource: ClosureUntrackedProcedureDataSource(
                catalogProvider: { () async throws(UntrackedProcedureError) -> UntrackedProcedureDTO in
                    throw error
                }
            )
        )
        let useCase = CheckUntrackedProcedureUseCase(repository: repository)

        await #expect(throws: error) {
            _ = try await useCase.isUntracked(for: url)
        }
    }
}

// swiftformat:enable all
// swiftlint:enable all

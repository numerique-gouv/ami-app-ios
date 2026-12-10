//
//  TrustZoneFeatureTests.swift
//
//  End-to-end tests through `TrustZoneFeature` (as `any TrustZoneGate`),
//  plus the use case passthrough.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing

@testable import AMI_Staging

private struct StubTrustZoneRepository: TrustZoneRepository, Sendable {
    let result: Bool

    func isTrusted(for url: URL) async -> Bool {
        result
    }
}

@Suite("CheckTrustZoneUseCase")
@MainActor
struct CheckTrustZoneUseCaseTests {
    @Test func returnsRepositoryValue() async {
        let trueUseCase = CheckTrustZoneUseCase(repository: StubTrustZoneRepository(result: true))
        let falseUseCase = CheckTrustZoneUseCase(repository: StubTrustZoneRepository(result: false))
        let url = URL(string: "https://example.com")!

        #expect(await trueUseCase.isTrusted(url: url) == true)
        #expect(await falseUseCase.isTrusted(url: url) == false)
    }
}

@Suite("TrustZoneFeature — end to end")
@MainActor
struct TrustZoneFeatureTests {
    @Test func configuredZoneIsTrustedEndToEnd() async {
        let feature = TrustZoneFeature(
            repository: CachingExpiringTrustZoneRepository(
                dataSource: ScriptedTrustZoneDataSource.success([".*\\.trusted\\.example"]),
                catalogTTL: defaultCatalogTTL
            )
        )

        #expect(await feature.isTrusted(for: URL(string: "https://a.trusted.example")!) == true)
        #expect(await feature.isTrusted(for: URL(string: "https://a.untrusted.example")!) == false)
    }

    /// Dark twin: a fetch failure must never break the host — the check
    /// degrades to the gouv.fr-only fallback instead of throwing.
    @Test func featureDegradesToFallbackOnFailure() async {
        let feature = TrustZoneFeature(
            repository: CachingExpiringTrustZoneRepository(
                dataSource: ScriptedTrustZoneDataSource.failing(.unableToFetch(nil)),
                catalogTTL: defaultCatalogTTL
            )
        )

        #expect(await feature.isTrusted(for: URL(string: "https://impots.gouv.fr")!) == true)
        #expect(await feature.isTrusted(for: URL(string: "https://malicious.example")!) == false)
    }

    /// Exercises the exact protocol surface the navigation handlers consume.
    @Test func featureServesAsTrustZoneGate() async {
        let gate: any TrustZoneGate = TrustZoneFeature(
            repository: CachingExpiringTrustZoneRepository(
                dataSource: ScriptedTrustZoneDataSource.success([".*\\.trusted\\.example"]),
                catalogTTL: defaultCatalogTTL
            )
        )

        #expect(await gate.isTrusted(for: URL(string: "https://a.trusted.example")!) == true)
    }
}

// swiftformat:enable all
// swiftlint:enable all

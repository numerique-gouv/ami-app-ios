//
//  TrustZonesRepositoryTests.swift
//
//  CachingExpiringTrustZonesRepository: mapping/validation guards,
//  matching semantics, cache behavior and fallback policy.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation
import Testing

@testable import AMI_Staging

let defaultCatalogTTL = TimeInterval(3600.0)

@Suite("TrustZonesRepository — mapping & validation")
@MainActor
struct TrustZonesRepositoryMappingTests {

    private func makeRepository(_ dataSource: ScriptedTrustZonesDataSource)
        -> CachingExpiringTrustZonesRepository {
            CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: defaultCatalogTTL)
    }

    @Test func validPatternsAreHonored() async {
        let repository = makeRepository(.success([".*\\.trusted\\.example"]))

        #expect(await repository.isTrusted(for: URL(string: "https://service.trusted.example/page")!) == true)
        #expect(await repository.isTrusted(for: URL(string: "https://service.untrusted.example/page")!) == false)
    }

    @Test func emptyPatternsAreDropped() async {
        let repository = makeRepository(.success(["", ".*\\.kept\\.example"]))

        #expect(await repository.isTrusted(for: URL(string: "https://a.kept.example")!) == true)
    }

    @Test func invalidPatternsAreDropped() async {
        let repository = makeRepository(.success(["(", ".*\\.kept\\.example"]))

        #expect(await repository.isTrusted(for: URL(string: "https://a.kept.example")!) == true)
    }

    @Test func allPatternsInvalidFallsBackToGouvFr() async {
        let repository = makeRepository(.success(["(", "["]))

        #expect(await repository.isTrusted(for: URL(string: "https://impots.gouv.fr")!) == true)
        #expect(await repository.isTrusted(for: URL(string: "https://example.com")!) == false)
    }

    @Test func emptyCatalogFallsBackToGouvFr() async {
        let repository = makeRepository(.success([]))

        #expect(await repository.isTrusted(for: URL(string: "https://impots.gouv.fr")!) == true)
        #expect(await repository.isTrusted(for: URL(string: "https://example.com")!) == false)
    }
}

@Suite("TrustZonesRepository — matching semantics")
@MainActor
struct TrustZonesRepositoryMatchingTests {
    private func makeRepository(_ dataSource: ScriptedTrustZonesDataSource)
        -> CachingExpiringTrustZonesRepository {
        CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: defaultCatalogTTL)
    }

    @Test func unanchoredPatternMatchesWholeHostOnly() async {
        let repository = makeRepository(.success(["gouv.fr"]))

        // Whole-host match: the pattern must consume the entire host.
        #expect(await repository.isTrusted(for: URL(string: "https://gouv.fr/")!) == true)
        #expect(await repository.isTrusted(for: URL(string: "https://notgouv.fr/")!) == false)
    }

    @Test func hostlessURLIsNotTrusted() async {
        let repository = makeRepository(.success([".*\\.trusted\\.example"]))

        #expect(await repository.isTrusted(for: URL(string: "about:blank")!) == false)
    }

    /// Documents current behavior: the fallback `.*\.gouv\.fr` requires a
    /// subdomain, so the apex `gouv.fr` itself is NOT trusted by the fallback.
    @Test func apexGouvFrDoesNotMatchFallback() async {
        let repository = makeRepository(.success([])) // forces the fallback catalog

        #expect(await repository.isTrusted(for: URL(string: "https://gouv.fr/")!) == false)
        #expect(await repository.isTrusted(for: URL(string: "https://sub.gouv.fr/")!) == true)
    }
}

@Suite("TrustZonesRepository — cache behavior")
@MainActor
struct TrustZonesRepositoryCacheTests {
    @Test func dataSourceIsCalledOnceAcrossRepeatedChecks() async {
        let dataSource = ScriptedTrustZonesDataSource.success([".*\\.trusted\\.example"])
        let repository = CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: defaultCatalogTTL)
        let url = URL(string: "https://a.trusted.example")!

        _ = await repository.isTrusted(for: url)
        _ = await repository.isTrusted(for: url)
        _ = await repository.isTrusted(for: url)

        #expect(await dataSource.fetchCount == 1)
    }

    @Test func concurrentChecksCoalesceIntoSingleFetch() async {
        let dataSource = ScriptedTrustZonesDataSource.success([".*\\.trusted\\.example"])
        let repository = CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: defaultCatalogTTL)
        let url = URL(string: "https://a.trusted.example")!

        let results = await withTaskGroup(of: Bool.self) { group in
            for _ in 0..<5 {
                group.addTask { await repository.isTrusted(for: url) }
            }
            return await group.reduce(into: [Bool]()) { $0.append($1) }
        }

        #expect(results.allSatisfy { $0 })
        #expect(await dataSource.fetchCount == 1)
    }

    @Test func failureIsNotCachedAndNextCheckRefetches() async {
        let dataSource = ScriptedTrustZonesDataSource(
            outcomes: [
                .failure(.unableToFetch(nil)),
                .success(TrustZonesDTO(trustedUrls: [".*\\.kept\\.example"])),
            ]
        )
        let repository = CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: defaultCatalogTTL)
        let url = URL(string: "https://a.kept.example")!

        // First check: fetch fails → fallback catalog only.
        #expect(await repository.isTrusted(for: url) == false)
        #expect(await dataSource.fetchCount == 1)

        // Second check: failure was NOT cached → refetches, real catalog applies.
        #expect(await repository.isTrusted(for: url) == true)
        #expect(await dataSource.fetchCount == 2)
    }

    /// A negative TTL forces catalogLoadDate + catalogTTL >= .now
    /// to always be false, so every check re-fetches — no clock injection needed.
    @Test func catalogExpiresAfterTTL() async {
        let dataSource = ScriptedTrustZonesDataSource.success([".*\\.trusted\\.example"])
        let repository = CachingExpiringTrustZonesRepository(dataSource: dataSource, catalogTTL: -1)
        let url = URL(string: "https://a.trusted.example")!
        
        _ = await repository.isTrusted(for: url)
        _ = await repository.isTrusted(for: url)
        
        #expect(await dataSource.fetchCount == 2)
    }
}

@Suite("TrustZonesRepository — fallback on failure")
@MainActor
struct TrustZonesRepositoryFallbackTests {
    @Test func onFetchFailureOnlyGouvFrIsTrusted() async {
        let repository = CachingExpiringTrustZonesRepository(
            dataSource: ScriptedTrustZonesDataSource.failing(.unableToFetch(nil)),
            catalogTTL: defaultCatalogTTL
        )

        // Degrade, never break the host: the check always returns.
        #expect(await repository.isTrusted(for: URL(string: "https://impots.gouv.fr")!) == true)
        #expect(await repository.isTrusted(for: URL(string: "https://malicious.example")!) == false)
    }
}

// swiftformat:enable all
// swiftlint:enable all

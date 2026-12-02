//
//  CachingExpiringTrustZoneRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

/// Trust zone repository with an in-memory, TTL-bounded cache.
///
/// Self-loading: `isTrusted(for:)` fetches the catalog on demand — callers
/// never "prepare" it first.
///
/// - A loaded catalog is fresh for `catalogTTL` seconds; the first check
///   after expiry re-fetches.
/// - Concurrent checks coalesce into the single in-flight fetch.
/// - A fetch failure is **not** cached: the check degrades to the
///   `gouv.fr`-only fallback and the next check retries the fetch.
final actor CachingExpiringTrustZoneRepository {
    private typealias TrustZoneItem = SendableRegex

    /// Last-resort catalog, used when a fetch fails or the fetched catalog
    /// holds no valid pattern: only `*.gouv.fr` hosts are trusted.
    private static let fallbackTrustZoneItem: TrustZoneItem = try! .init(Regex(Secrets.trustZoneFallback))
    // swiftlint:disable:previous force_try

    private let dataSource: any TrustZoneDataSource
    /// The loaded catalog, or `nil` if not loaded (or invalidated).
    private var catalog: [TrustZoneItem]?
    /// When `catalog` was loaded; drives the TTL check.
    private var catalogLoadDate: Date?
    /// Freshness period of a loaded catalog, in seconds.
    private let catalogTTL: TimeInterval
    /// The in-flight catalog fetch, if any; concurrent checks await it
    /// instead of triggering a new fetch.
    private var loadTask: Task<[TrustZoneItem], Never>?

    init(dataSource: TrustZoneDataSource, catalogTTL: TimeInterval) {
        self.dataSource = dataSource
        self.catalogTTL = catalogTTL
    }

    /// Returns `true` if the URL host whole-matches any pattern in the trust
    /// zone catalog, loading the catalog first if needed.
    ///
    /// Never throws: a load failure degrades to the fallback catalog.
    /// URLs without a host (e.g. `about:blank`) are never trusted.
    func isTrusted(for url: URL) async -> Bool {
        guard let urlHost = url.host() else {
            return false
        }

        ensureCatalogIsValid()

        return await (ensureCatalogIsLoaded().first { (try? $0.regex.wholeMatch(in: urlHost)) != nil }) != nil
    }

    /// Invalidates the catalog if it was never loaded or is older than `catalogTTL`
    private func ensureCatalogIsValid() {
        guard catalog != nil,
              let catalogLoadDate,
              catalogLoadDate + catalogTTL >= .now else {
            catalog = nil
            catalogLoadDate = nil
            return
        }
    }

    /// Returns the loaded catalog, fetching it first if needed.
    private func ensureCatalogIsLoaded() async -> [TrustZoneItem] {
        if let catalog {
            return catalog
        }
        return await fetchTrustZone()
    }

    /// Fetches the catalog from the data source, coalescing concurrent calls
    /// into one in-flight fetch. On failure, returns the fallback catalog
    /// **without** caching it, so the next check retries the fetch.
    private func fetchTrustZone() async -> [TrustZoneItem] {
        if let loadTask {
            return await loadTask.value
        }

        let loadTask = Task {
            do {
                let dtos = try await dataSource.fetchTrustZone()
                let mappedCatalog = Self.map(dtos)
                catalog = mappedCatalog
                catalogLoadDate = .now
                return mappedCatalog
            } catch {
                return [Self.fallbackTrustZoneItem]
            }
        }

        self.loadTask = loadTask

        defer {
            self.loadTask = nil
        }

        return await loadTask.value
    }

    /// Maps the DTO to compiled patterns.
    ///
    /// Drops empty strings and patterns that fail to compile. If no valid
    /// pattern remains, returns the fallback catalog.
    private static func map(_ dtos: TrustZoneDTO) -> [TrustZoneItem] {
        let result: [TrustZoneItem] = dtos.trustedUrls.compactMap { dto in
            // Verify Alias pattern is not empty and can initialise a Regex.
            guard !dto.isEmpty,
                  let regex: TrustZoneItem = try? .init(Regex(dto)) else {
                return nil
            }

            return regex
        }

        guard result.count > 0 else {
            return [fallbackTrustZoneItem]
        }

        return result
    }
}

extension CachingExpiringTrustZoneRepository: TrustZoneRepository {}

//
//  CachingExpiringTrustZoneRepository.swift
//  AMI-Preproduction
//
//  Created by Nicolas Buquet on 02/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

final actor CachingExpiringTrustZoneRepository {
    private typealias TrustZoneItem = SendableRegex

    // swiftlint:disable:next force_try
    private static let fallbackTrustZoneItem: TrustZoneItem = try! .init(Regex(".*\\.gouv\\.fr"))
    private static let fallbackTrustZoneItem: TrustZoneItem = try! .init(Regex(Secrets.trustZoneFallback))

    private let dataSource: any TrustZoneDataSource
    private var catalog: [TrustZoneItem]?
    private var catalogLoadDate: Date?
    private let catalogTTL: TimeInterval

    private var loadTask: Task<[TrustZoneItem], Never>?

    init(dataSource: TrustZoneDataSource, catalogTTL: TimeInterval) {
        self.dataSource = dataSource
        self.catalogTTL = catalogTTL
    }

    /// Return `true` if URL host matches any item in trust zones.
    func isTrusted(for url: URL) async -> Bool {
        guard let urlHost = url.host() else {
            return false
        }

        ensureCatalogIsValid()

        return await (ensureCatalogIsLoaded().first { (try? $0.regex.wholeMatch(in: urlHost)) != nil }) != nil
    }

    private func ensureCatalogIsValid() {
        guard catalog != nil,
              let catalogLoadDate,
              catalogLoadDate + catalogTTL >= .now else {
            catalog = nil
            catalogLoadDate = nil
            return
        }
    }

    private func ensureCatalogIsLoaded() async -> [TrustZoneItem] {
        if let catalog {
            return catalog
        }
        return await fetchTrustZone()
    }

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

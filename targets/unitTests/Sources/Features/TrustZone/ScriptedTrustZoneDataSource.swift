//
//  ScriptedTrustZoneDataSource.swift
//
//  Test double for `TrustZoneDataSource`: replays a queue of outcomes
//  (the last one repeats) and counts fetch invocations.
//

// swiftlint:disable all
// swiftformat:disable all

import Foundation

@testable import AMI_Staging

actor ScriptedTrustZoneDataSource: TrustZoneDataSource {
    enum Outcome {
        case success(TrustZoneDTO)
        case failure(TrustZoneError)
    }

    private var outcomes: [Outcome]
    private(set) var fetchCount = 0

    init(outcomes: [Outcome]) {
        precondition(!outcomes.isEmpty)
        self.outcomes = outcomes
    }

    func fetchTrustZone() async throws(TrustZoneError) -> TrustZoneDTO {
        fetchCount += 1
        // Each call consumes the next outcome; the last one repeats.
        let outcome = outcomes[min(fetchCount - 1, outcomes.count - 1)]
        switch outcome {
        case let .success(dto):
            return dto
        case let .failure(error):
            throw error
        }
    }
}

extension ScriptedTrustZoneDataSource {
    static func success(_ patterns: [String]) -> Self {
        .init(outcomes: [.success(TrustZoneDTO(trustedUrls: patterns))])
    }

    static func failing(_ error: TrustZoneError) -> Self {
        .init(outcomes: [.failure(error)])
    }
}

// swiftformat:enable all
// swiftlint:enable all

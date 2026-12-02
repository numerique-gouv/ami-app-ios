//
//  URLResponse+HTTPResponse.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 08/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

extension URLResponse {
    /// Whether this response is an `HTTPURLResponse`.
    var isHTTPResponse: Bool {
        self is HTTPURLResponse
    }

    /// The HTTP status code, or `nil` if the response is not an HTTP response.
    var httpStatusCode: Int? {
        (self as? HTTPURLResponse)?.statusCode
    }

    /// Whether the HTTP status code is in the 2xx success range.
    ///
    /// Returns `false` for non-HTTP responses — call sites that need to
    /// distinguish the two cases should check `isHTTPResponse` first.
    var isHTTPStatusCodeOk: Bool {
        guard let statusCode = httpStatusCode else {
            return false
        }
        return (200 ..< 300).contains(statusCode)
    }
}

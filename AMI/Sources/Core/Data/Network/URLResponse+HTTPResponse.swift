//
//  URLResponse+HTTPResponse.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 08/12/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation

extension URLResponse {
    var isHTTPResponse: Bool {
        self is HTTPURLResponse
    }

    var httpStatusCode: Int? {
        (self as? HTTPURLResponse)?.statusCode
    }

    var isHTTPStatusCodeOk: Bool {
        guard let statusCode = httpStatusCode else {
            return false
        }
        return (200 ..< 300).contains(statusCode)
    }
}

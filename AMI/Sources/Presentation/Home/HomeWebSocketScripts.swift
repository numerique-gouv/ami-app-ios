//
//  HomeWebSocketScripts.swift
//  AMI-xcodegen
//
//  Created by Nicolas Buquet on 30/11/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import WebKit

class HomeWebSocketScripts {
    // Enumerate existing scripts
    enum Script: String {
        case webSocket
    }

    var scripts: [UserScript]

    required init() {
        scripts = [
            UserScript(name: Script.webSocket.rawValue,
                       script: WKUserScript(source: Self.getWebSocketScript(),
                                            injectionTime: .atDocumentStart,
                                            forMainFrameOnly: true)),
        ]
    }

    // This creates window.WebSocket.emitRegenerateEvent() function.
    private static func getWebSocketScript() -> String {
        """
        (function() {
            window.WebSocket = window.WebSocket || {};

            window.WebSocket.emitRegenerateEvent = function() {
                window.dispatchEvent(new Event('ami:regenerate-websocket'));
            };
        })();
        console.log('WebSocketScripts initialized');
        """
    }

    /// Builds the javascript call to emit `ami:regenerate-websocket` event.
    static func javascriptToEmitRegenerateEvent() -> String {
        "window.WebSocket?.emitRegenerateEvent()"
    }
}

extension HomeWebSocketScripts: WebViewUserScripts {
    func userScriptEmittedMessage(_ message: WKScriptMessage, for viewModel: SwiftUIWebView.ViewModel) {
        // This script emits no messages.
    }
}

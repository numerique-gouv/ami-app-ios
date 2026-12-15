//
//  HomeUserScripts.swift
//  AMI-Production
//
//  Created by Nicolas Buquet on 13/02/2026.
//  Copyright © 2026 DINUM. All rights reserved.
//

import Foundation
import SwiftUI
import WebKit

class HomeUserScripts {
    // Enumerate existing scripts
    enum Script: String {
        case nativeBridge = "NativeBridge"
        case consoleLog
    }

    // Enumerate existing events
    enum Event: String {
        case userLoggedIn = "user_logged_in"
        case userLoggedOut = "user_logged_out"
        case webappBridgeReady
        case showPushNotificationConsentDialog = "show_push_notification_consent_dialog"
        // WebKit blocks programmatic focus by design, So virtual keyboard doesn't appear on iOS WKWebView
        // when a JS script call `.focus()` not directly fired by a user interaction.
        // But virtual keyboard appears when the `.focus()` command is inited by on iOS injected javascript.
        // See https://github.com/WebKit/WebKit/pull/2907#issuecomment-1833002688
        case openKeyboard = "open_keyboard"
    }

    // `openKeyboard` event payload
    private struct OpenKeyboardPayload: Decodable {
        let inputId: String
    }

    typealias UserLoggedInAction = () -> Void
    typealias UserLoggedOutAction = () -> Void
    typealias WebappIsReadyAction = () -> Void
    typealias PresentNotificationsActivationAction = () -> Void

    var scripts: [UserScript]
    var userLoggedInAction: UserLoggedInAction?
    var userLoggedOutAction: UserLoggedOutAction?
    var webappIsReadyAction: WebappIsReadyAction?
    var presentNotificationsActivationDialogAction: PresentNotificationsActivationAction?

    required init() {
        scripts = [
            UserScript(name: Script.nativeBridge.rawValue,
                       script: WKUserScript(source: Self.nativeBridgeScript,
                                            injectionTime: .atDocumentStart,
                                            forMainFrameOnly: false)),
            UserScript(name: Script.consoleLog.rawValue,
                       script: WKUserScript(source: Self.consoleLogScript,
                                            injectionTime: .atDocumentStart,
                                            forMainFrameOnly: false)),
        ]
    }

    // This creates window.NativeBridge.onEvent() that wraps the iOS messaging
    private static let nativeBridgeScript = """
    window.NativeBridge = {
        onEvent: function(eventName, data) {
            window.webkit.messageHandlers.NativeBridge.postMessage({
                event: eventName,
                data: data
            });
        }
    };
    console.log('NativeBridge initialized');
    """

    // JavaScript to capture console logs
    private static let consoleLogScript = """
    (function() {
        function sendLog(level, args) {
            var message = Array.prototype.slice.call(args).map(function(arg) {
                if (typeof arg === 'object') {
                    try {
                        return JSON.stringify(arg);
                    } catch (e) {
                        return String(arg);
                    }
                }
                return String(arg);
            }).join(' ');
            //
            window.webkit.messageHandlers.consoleLog.postMessage({
                level: level,
                message: message
            });
        }
        //
        var originalLog = console.log;
        var originalWarn = console.warn;
        var originalError = console.error;
        var originalInfo = console.info;
        var originalDebug = console.debug;
        //
        console.log = function() {
            sendLog('log', arguments);
            originalLog.apply(console, arguments);
        };
        //
        console.warn = function() {
            sendLog('warn', arguments);
            originalWarn.apply(console, arguments);
        };
        //
        console.error = function() {
            sendLog('error', arguments);
            originalError.apply(console, arguments);
        };
        //
        console.info = function() {
            sendLog('info', arguments);
            originalInfo.apply(console, arguments);
        };
        //
        console.debug = function() {
            sendLog('debug', arguments);
            originalDebug.apply(console, arguments);
        };
    })();
    """
}

extension HomeUserScripts: WebViewUserScripts {
    func userScriptEmittedMessage(_ message: WKScriptMessage, for viewModel: SwiftUIWebView.ViewModel) {
        switch Script(rawValue: message.name) {
        case .consoleLog:
            printLog(message)
        case .nativeBridge:
            processMessage(message, for: viewModel)
        case .none:
            // Ignore unknown script message names
            break
        }
    }

    func printLog(_ message: WKScriptMessage) {
        guard message.name == Script.consoleLog.rawValue,
              let body = message.body as? [String: Any],
              let level = body["level"] as? String,
              let logMessage = body["message"] as? String else { return }

        switch level {
        case "error":
            AppLog.view.error("\(AppLog.logHeader(self)) ❌ ERROR: \(logMessage)")
        case "warn":
            AppLog.view.warning("\(AppLog.logHeader(self)) ⚠️ WARN: \(logMessage)")
        case "info":
            AppLog.view.info("\(AppLog.logHeader(self)) ℹ️ INFO: \(logMessage)")
        case "debug":
            AppLog.view.debug("\(AppLog.logHeader(self)) 🔍 DEBUG: \(logMessage)")
        default:
            AppLog.view.notice("\(AppLog.logHeader(self)) 📝 LOG: \(logMessage)")
        }
    }

    func processMessage(_ message: WKScriptMessage, for viewModel: SwiftUIWebView.ViewModel) {
        // Parse the message from JavaScript (format: {event: string, data: any})
        // `data` is transmitted in String format because of Android.
        if let messageBody = message.body as? [String: Any],
           let eventName = messageBody["event"] as? String {
            let payloadAsString = messageBody["data"] as? String
            // Get `data` and convert it from String to Data type.
            let payloadAsData = payloadAsString?.data(using: .utf8)

            AppLog.view.notice("\(AppLog.logHeader(self)) Event received: \(eventName) - \(payloadAsString ?? "<no payload>")")

            switch Event(rawValue: eventName) {
            case .userLoggedIn:
                userLoggedInAction?()
            case .userLoggedOut:
                userLoggedOutAction?()
            case .webappBridgeReady:
                webappIsReadyAction?()
            case .showPushNotificationConsentDialog:
                // The web application checked that notifications activation need to be proposed.
                presentNotificationsActivationDialogAction?()
            case .openKeyboard:
                // `data` parameter is received as a String (not a JSON object). Try to convert it to a JSON object.
                if let payloadAsData,
                   let payload = try? JSONDecoder().decode(OpenKeyboardPayload.self, from: payloadAsData) {
                    Task { @MainActor in
                        await viewModel.openKeyboard(for: payload.inputId)
                    }
                }
            default:
                break
            }
        }
    }
}

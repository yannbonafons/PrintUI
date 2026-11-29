//
//  RemoteLogger.swift
//  PrintUI
//
//  Created by Yann Bonafons on 01/04/2026.
//

import Foundation
import OSLog

/// Default provider forwarding every event to `os.Logger`, with a per-subsystem/category logger cache.
nonisolated public struct ConsoleLogger: LogProvider {
    private struct LoggerKey: Hashable {
        let subsystem: String
        let category: String
    }

    private static let loggerCacheLock = NSLock()
    nonisolated(unsafe) private static var loggerCache: [LoggerKey: Logger] = [:]

    public init() {}

    public func log(_ event: LogEvent) {
        let subsystem = event.subsystem.identifier
        let category = event.category.identifier

        let logger = cachedLogger(subsystem: subsystem, category: category)
        let payload = formattedPayload(for: event)

        switch event.level {
        case .debug:
            logger.debug("\(payload, privacy: .public)")
        case .info:
            logger.info("\(payload, privacy: .public)")
        case .error:
            logger.error("\(payload, privacy: .public)")
        }
    }

    /// Builds the printed text: level prefix + message, then the error (if any), then the metadata.
    func formattedPayload(for event: LogEvent) -> String {
        let metadata = event.mergedMetadata
            .sorted { $0.key < $1.key }
            .map { "\($0.key): \($0.value)" }
            .joined(separator: "\n")

        var payload = "\(event.level.prefix) - \(event.message)"

        if let error = event.error {
            payload += "\n- Error:\n\(describe(error))"
        }

        if !metadata.isEmpty {
            payload += "\n- Metadata:\n\(metadata)"
        }

        return payload
    }

    /// Localized description, plus the technical description (type, case, `NSError` domain/code…) when it adds information.
    private func describe(_ error: any Error) -> String {
        let localized = error.localizedDescription
        let technical = String(reflecting: error)
        return localized == technical ? localized : "\(localized)\n\(technical)"
    }

    private func cachedLogger(subsystem: String, category: String) -> Logger {
        let key = LoggerKey(subsystem: subsystem, category: category)

        ConsoleLogger.loggerCacheLock.lock()
        defer { ConsoleLogger.loggerCacheLock.unlock() }

        if let cachedLogger = ConsoleLogger.loggerCache[key] {
            return cachedLogger
        }

        let logger = Logger(subsystem: subsystem, category: category)
        ConsoleLogger.loggerCache[key] = logger
        return logger
    }
}

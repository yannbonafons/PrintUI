//
//  LogEvent.swift
//  PrintUI
//
//  Created by Yann Bonafons on 01/04/2026.
//

/// A single log entry dispatched by `LoggerManager` to every ready `LogProvider`.
nonisolated public struct LogEvent: Sendable {
    /// Severity of the event. Providers are responsible for filtering on it if needed.
    public let level: LogLevel
    public let message: String
    public let subsystem: any LoggerSubsystemProtocol
    public let category: any LoggerCategoryProtocol
    /// Source file that emitted the event (`#fileID`).
    public let file: String
    /// Source line that emitted the event.
    public let line: Int
    /// Function that emitted the event.
    public let function: String
    /// User-provided metadata, without `file`, `line` and `function`.
    public let metadata: LogMetadata
    /// The underlying error, only set through `logError(_:error:)`. It is not added to `metadata`; providers decide how to use it.
    public let error: (any Error)?

    /// Merge `metadata` with `file`, `line` and `function`
    public var mergedMetadata: LogMetadata {
        var finalMetadata: LogMetadata = [
            .file: file,
            .line: String(line),
            .function: function
        ]
        
        metadata.forEach { key, value in
            finalMetadata[key] = value
        }
        
        return finalMetadata
    }

    public init(level: LogLevel,
                message: String,
                subsystem: any LoggerSubsystemProtocol,
                category: any LoggerCategoryProtocol,
                file: String,
                line: Int,
                function: String,
                metadata: LogMetadata = [:],
                error: (any Error)? = nil) {
        self.level = level
        self.message = message
        self.subsystem = subsystem
        self.category = category
        self.file = file
        self.line = line
        self.function = function
        self.metadata = metadata
        self.error = error
    }
}

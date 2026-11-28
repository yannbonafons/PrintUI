//
//  LogEvent.swift
//  PrintUI
//
//  Created by Yann Bonafons on 01/04/2026.
//

nonisolated public struct LogEvent: Sendable {
    public let level: LogLevel
    public let message: String
    public let subsystem: any LoggerSubsystemProtocol
    public let category: any LoggerCategoryProtocol
    public let file: String
    public let line: Int
    public let function: String
    public let metadata: LogMetadata
    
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
                metadata: LogMetadata = [:]) {
        self.level = level
        self.message = message
        self.subsystem = subsystem
        self.category = category
        self.file = file
        self.line = line
        self.function = function
        self.metadata = metadata
    }
}

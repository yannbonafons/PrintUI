//
//  LoggerGlobalFunctions.swift
//  PrintUI
//
//  Created by Yann Bonafons on 11/05/2026.
//

/// Logs a message at the `.debug` level.
public nonisolated func logDebug(
    _ message: String,
    metadata: LogMetadata = [:],
    subsystem: LoggerSubsystemProtocol? = nil,
    category: LoggerCategoryProtocol? = nil,
    file: String = #fileID,
    line: Int = #line,
    function: String = #function
) {
    LoggerManager.instance.log(
        .debug,
        message,
        metadata: metadata,
        subsystem: subsystem,
        category: category,
        file: file,
        line: line,
        function: function
    )
}

/// Logs a message at the `.info` level.
public nonisolated func logInfo(
    _ message: String,
    metadata: LogMetadata = [:],
    subsystem: LoggerSubsystemProtocol? = nil,
    category: LoggerCategoryProtocol? = nil,
    file: String = #fileID,
    line: Int = #line,
    function: String = #function
) {
    LoggerManager.instance.log(
        .info,
        message,
        metadata: metadata,
        subsystem: subsystem,
        category: category,
        file: file,
        line: line,
        function: function
    )
}

/// Logs a message at the `.error` level.
/// - Parameter error: The underlying error, forwarded to providers through `LogEvent.error`.
public nonisolated func logError(
    _ message: String,
    error: (any Error)? = nil,
    metadata: LogMetadata = [:],
    subsystem: LoggerSubsystemProtocol? = nil,
    category: LoggerCategoryProtocol? = nil,
    file: String = #fileID,
    line: Int = #line,
    function: String = #function
) {
    LoggerManager.instance.log(
        .error,
        message,
        error: error,
        metadata: metadata,
        subsystem: subsystem,
        category: category,
        file: file,
        line: line,
        function: function
    )
}

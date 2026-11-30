import Foundation

/// Actual transferred bytes. A missing content length must not become a fake percentage.
public struct DownloadProgress: Sendable, Equatable {
    public let receivedBytes: Int64
    public let totalBytes: Int64?

    public init(receivedBytes: Int64, totalBytes: Int64?) {
        self.receivedBytes = max(0, receivedBytes)
        self.totalBytes = totalBytes.flatMap { $0 > 0 ? $0 : nil }
    }

    public var fraction: Double? {
        totalBytes.map { min(1, max(0, Double(receivedBytes) / Double($0))) }
    }
}

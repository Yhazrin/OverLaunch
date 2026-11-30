import Foundation

/// A delegate-based download task is required: URLSession's async convenience
/// download API suppresses incremental download delegate callbacks.
final class DownloadProgressDelegate: NSObject, URLSessionDownloadDelegate, @unchecked Sendable {
    private let report: @Sendable (DownloadProgress) -> Void
    private let lock = NSLock()
    private var cancelled = false
    private var task: URLSessionDownloadTask?
    private var session: URLSession?
    private var continuation: CheckedContinuation<(URL, URLResponse), any Error>?
    // The following fields are only accessed on URLSession's serial delegate queue.
    private var lastReport = Date.distantPast
    private var completed: (URL, URLResponse)?
    private var fileError: (any Error)?

    private init(report: @escaping @Sendable (DownloadProgress) -> Void) { self.report = report }

    static func download(from url: URL, configuration: URLSessionConfiguration,
                         report: @escaping @Sendable (DownloadProgress) -> Void) async throws -> (URL, URLResponse) {
        let delegate = DownloadProgressDelegate(report: report)
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { delegate.start(url, configuration: configuration, continuation: $0) }
        } onCancel: { delegate.cancel() }
    }

    private func start(_ url: URL, configuration: URLSessionConfiguration,
                       continuation: CheckedContinuation<(URL, URLResponse), any Error>) {
        lock.lock()
        guard !cancelled else { lock.unlock(); continuation.resume(throwing: CancellationError()); return }
        self.continuation = continuation
        let session = URLSession(configuration: configuration, delegate: self, delegateQueue: nil)
        self.session = session
        let task = session.downloadTask(with: url)
        self.task = task
        lock.unlock()
        task.resume()
    }

    private func cancel() {
        lock.lock(); cancelled = true; let task = task; lock.unlock()
        task?.cancel()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask,
                    didWriteData bytesWritten: Int64, totalBytesWritten: Int64,
                    totalBytesExpectedToWrite: Int64) {
        let now = Date()
        guard now.timeIntervalSince(lastReport) >= 0.1 ||
                (totalBytesExpectedToWrite > 0 && totalBytesWritten >= totalBytesExpectedToWrite) else { return }
        lastReport = now
        report(DownloadProgress(receivedBytes: totalBytesWritten, totalBytes: totalBytesExpectedToWrite))
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let saved = FileManager.default.temporaryDirectory.appendingPathComponent("overlaunch-download-" + UUID().uuidString)
        do {
            guard let response = downloadTask.response else { throw URLError(.badServerResponse) }
            try FileManager.default.moveItem(at: location, to: saved)
            try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: saved.path)
            completed = (saved, response)
        } catch {
            try? FileManager.default.removeItem(at: saved)
            fileError = error
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: (any Error)?) {
        lock.lock()
        let continuation = continuation
        self.continuation = nil; self.task = nil; self.session = nil
        let cancelled = cancelled
        lock.unlock()
        defer { session.finishTasksAndInvalidate() }
        if let failure = error ?? fileError ?? (cancelled ? CancellationError() : nil) {
            if let completed { try? FileManager.default.removeItem(at: completed.0) }
            continuation?.resume(throwing: failure)
        } else if let completed {
            continuation?.resume(returning: completed)
        } else {
            continuation?.resume(throwing: URLError(.badServerResponse))
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(request.url?.scheme == "https" ? request : nil)
    }
}

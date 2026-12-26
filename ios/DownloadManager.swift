import Foundation

final class DownloadManager: NSObject, URLSessionDownloadDelegate {
    static let shared = DownloadManager()
    private var pendingIds: [Int: String] = [:]

    private lazy var session: URLSession = {
        let config = URLSessionConfiguration.background(withIdentifier: "spotifyoffline.downloads")
        return URLSession(configuration: config, delegate: self, delegateQueue: nil)
    }()

    func localURL(for trackId: String) -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("tracks").appendingPathComponent("\(trackId).m4a")
    }

    func isDownloaded(_ trackId: String) -> Bool {
        FileManager.default.fileExists(atPath: localURL(for: trackId).path)
    }

    func download(track: Track) {
        let url = API.downloadURL(title: track.title, artist: track.artist)
        let task = session.downloadTask(with: url)
        pendingIds[task.taskIdentifier] = track.id
        task.resume()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        guard let trackId = pendingIds[downloadTask.taskIdentifier] else { return }
        let dest = localURL(for: trackId)
        try? FileManager.default.createDirectory(at: dest.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: dest)
        try? FileManager.default.moveItem(at: location, to: dest)
        pendingIds.removeValue(forKey: downloadTask.taskIdentifier)
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: .trackDownloaded, object: trackId)
        }
    }
}

extension Notification.Name {
    static let trackDownloaded = Notification.Name("trackDownloaded")
    static let spotifyAuthDone = Notification.Name("spotifyAuthDone")
}

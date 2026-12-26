import AVFoundation

final class PlayerManager {
    static let shared = PlayerManager()
    private var player: AVPlayer?

    func play(track: Track) {
        let url: URL
        if DownloadManager.shared.isDownloaded(track.id) {
            url = DownloadManager.shared.localURL(for: track.id)
        } else {
            url = API.downloadURL(title: track.title, artist: track.artist)
        }
        player = AVPlayer(url: url)
        player?.play()
    }

    func stop() {
        player?.pause()
        player = nil
    }
}

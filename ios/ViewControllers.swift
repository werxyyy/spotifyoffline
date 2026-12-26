import UIKit
import SafariServices

final class LoginViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Spotify Offline"
        view.backgroundColor = .white

        let button = UIButton(type: .system)
        button.setTitle("Connect Spotify", for: .normal)
        button.frame = CGRect(x: 40, y: 200, width: view.bounds.width - 80, height: 50)
        button.addTarget(self, action: #selector(connect), for: .touchUpInside)
        view.addSubview(button)

        NotificationCenter.default.addObserver(self, selector: #selector(authDone), name: .spotifyAuthDone, object: nil)
    }

    @objc func connect() {
        let safari = SFSafariViewController(url: API.loginURL)
        present(safari, animated: true)
    }

    @objc func authDone() {
        dismiss(animated: true) {
            self.navigationController?.pushViewController(PlaylistsViewController(), animated: true)
        }
    }
}

final class PlaylistsViewController: UITableViewController {
    var playlists: [[String: Any]] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Playlists"
        navigationItem.rightBarButtonItem = UIBarButtonItem(title: "Search", style: .plain, target: self, action: #selector(openSearch))
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        load()
    }

    @objc func openSearch() {
        navigationController?.pushViewController(SearchViewController(), animated: true)
    }

    func load() {
        API.getJSON("playlists") { json in
            self.playlists = (json?["items"] as? [[String: Any]]) ?? []
            self.tableView.reloadData()
        }
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { playlists.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        cell.textLabel?.text = playlists[indexPath.row]["name"] as? String
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        guard let id = playlists[indexPath.row]["id"] as? String else { return }
        let vc = TracksViewController()
        vc.playlistId = id
        vc.title = playlists[indexPath.row]["name"] as? String ?? ""
        navigationController?.pushViewController(vc, animated: true)
    }
}

final class TracksViewController: UITableViewController {
    var playlistId: String = ""
    var tracks: [Track] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.addObserver(self, selector: #selector(refreshRows), name: .trackDownloaded, object: nil)
        load()
    }

    func load() {
        API.getJSON("playlists/\(playlistId)/tracks") { json in
            let items = (json?["items"] as? [[String: Any]]) ?? []
            self.tracks = items.compactMap { item in
                guard let t = item["track"] as? [String: Any] else { return nil }
                return Track.from(spotifyTrackJSON: t)
            }
            self.tableView.reloadData()
        }
    }

    @objc func refreshRows() { tableView.reloadData() }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { tracks.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell") ?? UITableViewCell(style: .value1, reuseIdentifier: "cell")
        let t = tracks[indexPath.row]
        cell.textLabel?.text = t.title
        cell.detailTextLabel?.text = t.artist
        cell.accessoryType = DownloadManager.shared.isDownloaded(t.id) ? .checkmark : .detailButton
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        PlayerManager.shared.play(track: tracks[indexPath.row])
    }

    override func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        DownloadManager.shared.download(track: tracks[indexPath.row])
    }
}

final class SearchViewController: UITableViewController, UISearchBarDelegate {
    var results: [Track] = []
    let searchBar = UISearchBar()

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Search"
        searchBar.delegate = self
        searchBar.sizeToFit()
        tableView.tableHeaderView = searchBar
        NotificationCenter.default.addObserver(self, selector: #selector(refreshRows), name: .trackDownloaded, object: nil)
    }

    @objc func refreshRows() { tableView.reloadData() }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        guard let q = searchBar.text, !q.isEmpty else { return }
        API.getJSONWithQuery("search", query: ["q": q]) { json in
            let items = ((json?["tracks"] as? [String: Any])?["items"] as? [[String: Any]]) ?? []
            self.results = items.compactMap { Track.from(spotifyTrackJSON: $0) }
            self.tableView.reloadData()
        }
        searchBar.resignFirstResponder()
    }

    override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { results.count }

    override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell") ?? UITableViewCell(style: .value1, reuseIdentifier: "cell")
        let t = results[indexPath.row]
        cell.textLabel?.text = t.title
        cell.detailTextLabel?.text = t.artist
        cell.accessoryType = DownloadManager.shared.isDownloaded(t.id) ? .checkmark : .detailButton
        return cell
    }

    override func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        PlayerManager.shared.play(track: results[indexPath.row])
    }

    override func tableView(_ tableView: UITableView, accessoryButtonTappedForRowWith indexPath: IndexPath) {
        DownloadManager.shared.download(track: results[indexPath.row])
    }
}

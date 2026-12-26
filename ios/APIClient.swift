import Foundation

enum API {
    static let base = URL(string: "https://REPLACE-ME.up.railway.app")!

    static func getJSON(_ path: String, completion: @escaping ([String: Any]?) -> Void) {
        URLSession.shared.dataTask(with: base.appendingPathComponent(path)) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            DispatchQueue.main.async { completion(json) }
        }.resume()
    }

    static func getJSONWithQuery(_ path: String, query: [String: String], completion: @escaping ([String: Any]?) -> Void) {
        var comps = URLComponents(url: base.appendingPathComponent(path), resolvingAgainstBaseURL: false)!
        comps.queryItems = query.map { URLQueryItem(name: $0.key, value: $0.value) }
        URLSession.shared.dataTask(with: comps.url!) { data, _, _ in
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            DispatchQueue.main.async { completion(json) }
        }.resume()
    }

    static var loginURL: URL { base.appendingPathComponent("spotify/login") }

    static func downloadURL(title: String, artist: String) -> URL {
        var comps = URLComponents(url: base.appendingPathComponent("download"), resolvingAgainstBaseURL: false)!
        comps.queryItems = [URLQueryItem(name: "title", value: title), URLQueryItem(name: "artist", value: artist)]
        return comps.url!
    }
}

struct Track {
    let id: String
    let title: String
    let artist: String

    static func from(spotifyTrackJSON json: [String: Any]) -> Track? {
        guard let id = json["id"] as? String, let title = json["name"] as? String else { return nil }
        let artists = (json["artists"] as? [[String: Any]])?.compactMap { $0["name"] as? String } ?? []
        return Track(id: id, title: title, artist: artists.joined(separator: ", "))
    }
}

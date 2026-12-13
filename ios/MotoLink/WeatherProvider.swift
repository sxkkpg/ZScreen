import Foundation
import CoreLocation

final class WeatherProvider {
    struct Reading: Equatable {
        var temperature: Double
        var code: Int
    }

    private(set) var reading: Reading?
    var onChange: ((Reading) -> Void)?

    private var lastFetch: Date?
    private var lastPlace: CLLocation?
    private var inFlight = false
    private let session: URLSession = {
        let c = URLSessionConfiguration.ephemeral
        c.allowsCellularAccess = true
        c.waitsForConnectivity = false
        c.timeoutIntervalForRequest = 12
        c.timeoutIntervalForResource = 20
        c.httpCookieStorage = nil
        c.urlCache = nil
        return URLSession(configuration: c)
    }()

    func refreshIfNeeded(near coordinate: CLLocationCoordinate2D?) {
        guard let coordinate, !inFlight else { return }
        let place = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let stale = lastFetch.map { Date().timeIntervalSince($0) > (reading == nil ? 60 : 900) } ?? true
        let moved = lastPlace.map { $0.distance(from: place) > 5_000 } ?? true
        guard stale || (moved && (lastFetch.map { Date().timeIntervalSince($0) > 120 } ?? true)) else { return }
        fetch(place)
    }

    private func fetch(_ place: CLLocation) {
        let lat = (place.coordinate.latitude * 100).rounded() / 100
        let lon = (place.coordinate.longitude * 100).rounded() / 100
        var c = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        c.queryItems = [
            URLQueryItem(name: "latitude", value: String(format: "%.2f", lat)),
            URLQueryItem(name: "longitude", value: String(format: "%.2f", lon)),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code"),
        ]
        guard let url = c.url else { return }
        inFlight = true
        lastFetch = Date()
        session.dataTask(with: url) { [weak self] data, response, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                self.inFlight = false
                guard let data, (response as? HTTPURLResponse)?.statusCode == 200,
                      let r = Self.parse(data) else { return }
                self.lastPlace = place
                self.reading = r
                self.onChange?(r)
            }
        }.resume()
    }

    static func parse(_ data: Data) -> Reading? {
        guard data.count < 100_000,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let current = json["current"] as? [String: Any],
              let temp = current["temperature_2m"] as? Double,
              temp > -60, temp < 70 else { return nil }
        let code = (current["weather_code"] as? Int) ?? (current["weather_code"] as? Double).map { Int($0) } ?? -1
        return Reading(temperature: temp, code: code)
    }

    static func label(_ code: Int, _ lang: AppSettings.Language) -> String {
        let th = lang == .th || (lang == .system && Locale.preferredLanguages.first?.hasPrefix("th") == true)
        switch code {
        case 0: return th ? "แจ่มใส" : "Clear"
        case 1...3: return th ? "มีเมฆ" : "Cloudy"
        case 45, 48: return th ? "หมอก" : "Fog"
        case 51...67, 80...82: return th ? "ฝน" : "Rain"
        case 71...77, 85, 86: return th ? "หิมะ" : "Snow"
        case 95...99: return th ? "พายุ" : "Storm"
        default: return ""
        }
    }
}

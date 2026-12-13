import Foundation

enum AppInfo {
    static let name = "ZScreen"
    static let repository = URL(string: "https://github.com/sxkkpg/zscreen")!

    static var version: String {
        let v = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
        let b = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
        return "\(v) (\(b))"
    }
}

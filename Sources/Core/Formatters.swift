import Foundation

enum Formatters {
    static func bytes(_ value: Int64?) -> String {
        guard let value, value >= 0 else { return "—" }
        return ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }

    static func percent(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.1f%%", value)
    }

    static func rate(_ bytesPerSecond: Double?) -> String {
        guard let bytesPerSecond, bytesPerSecond > 0 else { return "0 B/s" }
        return ByteCountFormatter.string(fromByteCount: Int64(bytesPerSecond), countStyle: .file) + "/s"
    }

    static func mbps(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.2f MB/s", value)
    }

    static func temperature(_ value: Double?) -> String {
        guard let value, value > 0 else { return "—" }
        return String(format: "%.0f°C", value)
    }
}

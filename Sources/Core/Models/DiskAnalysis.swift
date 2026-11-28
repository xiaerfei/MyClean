import Foundation

struct DiskAnalysis: Decodable {
    let scanStatus: String?
    let path: String?
    let overview: Bool?
    let entries: [DiskEntry]?
    let largeFiles: [DiskEntry]?
    let totalSize: Int64?
    let totalFiles: Int?

    enum CodingKeys: String, CodingKey {
        case path, overview, entries
        case scanStatus = "scan_status"
        case largeFiles = "large_files"
        case totalSize = "total_size"
        case totalFiles = "total_files"
    }
}

struct DiskEntry: Decodable {
    let scanStatus: String?
    let name: String?
    let path: String?
    let size: Int64?
    let isDir: Bool?
    let lastAccess: String?
    let insight: Bool?
    let cleanable: Bool?

    enum CodingKeys: String, CodingKey {
        case name, path, size, insight, cleanable
        case scanStatus = "scan_status"
        case isDir = "is_dir"
        case lastAccess = "last_access"
    }
}

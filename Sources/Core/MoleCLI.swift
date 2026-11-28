import Foundation

enum MoleCLILocator {
    static func discover() -> URL? {
        let fileManager = FileManager.default
        var candidates = ["/opt/homebrew/bin/mo", "/usr/local/bin/mo", "/opt/mole/mole"]

        if let home = ProcessInfo.processInfo.environment["HOME"] {
            candidates.append("\(home)/.local/bin/mo")
        }
        if let path = ProcessInfo.processInfo.environment["PATH"] {
            candidates.append(contentsOf: path.split(separator: ":").map { String($0) + "/mo" })
        }

        let match = candidates.first { fileManager.isExecutableFile(atPath: $0) }
        return match.map { URL(fileURLWithPath: $0) }
    }
}

struct MoleCLIError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

final class MoleCLI: @unchecked Sendable {
    let executableURL: URL

    init(executableURL: URL) {
        self.executableURL = executableURL
    }

    func version() async throws -> String {
        let data = try await runData(["--version"])
        let text = String(data: data, encoding: .utf8) ?? ""
        let firstLine = text
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty }
        return firstLine ?? "未知版本"
    }

    func runJSON<T: Decodable>(_ arguments: [String]) async throws -> T {
        let data = try await runData(arguments)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            let preview = String(data: data.prefix(300), encoding: .utf8) ?? ""
            throw MoleCLIError(message: "解析 Mole 输出失败：\(error.localizedDescription)\n输出片段：\(preview)")
        }
    }

    private func runData(_ arguments: [String]) async throws -> Data {
        try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                do {
                    continuation.resume(returning: try self.runDataSync(arguments))
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    private func runDataSync(_ arguments: [String]) throws -> Data {
        let process = Process()
        process.executableURL = executableURL
        process.arguments = arguments

        let stdout = Pipe()
        let stderr = Pipe()
        process.standardOutput = stdout
        process.standardError = stderr

        do {
            try process.run()
        } catch {
            throw MoleCLIError(message: "无法启动 \(executableURL.path)：\(error.localizedDescription)")
        }

        let output = stdout.fileHandleForReading.readDataToEndOfFile()
        let errorData = stderr.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        if process.terminationStatus != 0 {
            let detail = String(data: errorData, encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw MoleCLIError(
                message: "Mole 执行失败（退出码 \(process.terminationStatus)）：\(detail.isEmpty ? "无错误详情" : detail)"
            )
        }
        return output
    }
}

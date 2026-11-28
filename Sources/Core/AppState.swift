import SwiftUI

@MainActor
final class AppState: ObservableObject {
    @Published var cliPath: String {
        didSet { UserDefaults.standard.set(cliPath, forKey: Self.pathKey) }
    }
    @Published var cliVersion = "尚未验证 Mole CLI"
    @Published var cliError: String?
    @Published var isValidating = false

    private(set) var cli: MoleCLI?

    private static let pathKey = "moleCLIPath"

    init() {
        let saved = UserDefaults.standard.string(forKey: Self.pathKey) ?? ""
        cliPath = saved.isEmpty ? (MoleCLILocator.discover()?.path ?? "") : saved
        if !cliPath.isEmpty {
            cli = MoleCLI(executableURL: URL(fileURLWithPath: cliPath))
        }
    }

    func validate() async {
        isValidating = true
        defer { isValidating = false }

        let trimmed = cliPath.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            cli = nil
            cliVersion = "未检测到 Mole CLI"
            cliError = "请运行 brew install mole，或在设置中手动指定 mo 的路径。"
            return
        }

        let url = URL(fileURLWithPath: (trimmed as NSString).expandingTildeInPath)
        guard FileManager.default.isExecutableFile(atPath: url.path) else {
            cli = nil
            cliError = "路径不可执行：\(url.path)"
            return
        }

        do {
            let instance = MoleCLI(executableURL: url)
            let version = try await instance.version()
            cli = instance
            cliPath = url.path
            cliVersion = version
            cliError = nil
        } catch {
            cli = nil
            cliError = error.localizedDescription
        }
    }

    func useAutoDetected() {
        cliPath = MoleCLILocator.discover()?.path ?? ""
        Task { await validate() }
    }
}

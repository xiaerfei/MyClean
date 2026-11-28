import SwiftUI

@MainActor
final class AnalyzerViewModel: ObservableObject {
    @Published var analysis: DiskAnalysis?
    @Published var isScanning = false
    @Published var errorMessage: String?

    func scan(cli: MoleCLI?, path: String) async {
        guard let cli else {
            errorMessage = "Mole CLI 不可用"
            return
        }

        isScanning = true
        errorMessage = nil
        let trimmed = path.trimmingCharacters(in: .whitespacesAndNewlines)
        let arguments = trimmed.isEmpty
            ? ["analyze", "--json"]
            : ["analyze", "--json", (trimmed as NSString).expandingTildeInPath]

        do {
            analysis = try await cli.runJSON(arguments)
        } catch {
            errorMessage = error.localizedDescription
        }
        isScanning = false
    }
}

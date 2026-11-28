import SwiftUI

@MainActor
final class DashboardViewModel: ObservableObject {
    @Published var snapshot: StatusSnapshot?
    @Published var errorMessage: String?
    @Published var isLoading = false
    @Published var autoRefresh = false

    private let stream = StatusStream()
    private var cli: MoleCLI?
    private var baseline: StatusSnapshot?

    init() {
        stream.onSnapshot = { [weak self] snapshot in
            Task { @MainActor in
                guard let self else { return }
                self.snapshot = self.baseline.map { snapshot.merged(with: $0) } ?? snapshot
                self.errorMessage = nil
                self.isLoading = false
            }
        }
        stream.onError = { [weak self] message in
            Task { @MainActor in self?.errorMessage = message }
        }
    }

    func configure(cli: MoleCLI?) {
        self.cli = cli
        if cli == nil {
            stream.stop()
            autoRefresh = false
        }
    }

    func refresh() async {
        guard let cli else {
            errorMessage = "Mole CLI 不可用"
            return
        }
        isLoading = true
        errorMessage = nil
        do {
            let full: StatusSnapshot = try await cli.runJSON(["status", "--json"])
            baseline = full
            snapshot = full
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func setAutoRefresh(_ enabled: Bool) {
        autoRefresh = enabled
        if enabled {
            guard let cli else {
                autoRefresh = false
                return
            }
            do {
                try stream.start(cli: cli, interval: 2)
            } catch {
                autoRefresh = false
                errorMessage = error.localizedDescription
            }
        } else {
            stream.stop()
        }
    }

    deinit {
        stream.stop()
    }
}

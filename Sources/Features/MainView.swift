import SwiftUI

struct MainView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            if let error = appState.cliError {
                HStack(spacing: 10) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text(error)
                        .font(.callout)
                    Spacer()
                    Button("重新检测") {
                        Task { await appState.validate() }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.orange.opacity(0.12))
            }

            TabView {
                DashboardView(cli: appState.cli, version: appState.cliVersion)
                    .tabItem {
                        Label("状态仪表盘", systemImage: "gauge.with.dots.needle.bottom.50percent")
                    }
                AnalyzerView(cli: appState.cli, version: appState.cliVersion)
                    .tabItem {
                        Label("磁盘分析", systemImage: "chart.pie")
                    }
            }
        }
        .task { await appState.validate() }
    }
}

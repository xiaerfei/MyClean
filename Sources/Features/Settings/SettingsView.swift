import SwiftUI
import AppKit

struct SettingsView: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        Form {
            Section("Mole CLI") {
                TextField("mo 可执行文件路径", text: $appState.cliPath)
                HStack {
                    Button("自动检测") { appState.useAutoDetected() }
                    Button("验证") { Task { await appState.validate() } }
                        .disabled(appState.isValidating)
                }
                LabeledContent("状态", value: appState.cliVersion)
                if let error = appState.cliError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }

            Section("权限") {
                Text("MyClean 需要「完全磁盘访问权限」才能读取废纸篓等受保护目录；请不要开启 App Sandbox。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button("打开隐私设置") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles")!)
                }
            }

            Section("安装") {
                Text("brew install mole")
                    .font(.system(.body, design: .monospaced))
                Link("Mole 项目主页", destination: URL(string: "https://github.com/tw93/mole")!)
            }
        }
        .padding()
        .frame(width: 460)
    }
}

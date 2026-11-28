import SwiftUI
import AppKit

struct AnalyzerView: View {
    let cli: MoleCLI?
    let version: String

    @StateObject private var viewModel = AnalyzerViewModel()
    @State private var path = NSHomeDirectory()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                TextField("要分析的目录，留空则分析全盘", text: $path)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit { runScan() }
                Button("全盘") { path = "" }
                Button("扫描") { runScan() }
                    .keyboardShortcut(.defaultAction)
                    .disabled(viewModel.isScanning)
            }

            if viewModel.isScanning {
                ProgressView("正在扫描，全盘分析通常需要几十秒…")
                    .frame(maxWidth: .infinity, minHeight: 260)
            } else if let error = viewModel.errorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.circle.fill")
                    Text(error)
                    Spacer()
                }
                .foregroundStyle(.red)
                .padding(12)
                .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
            } else if let analysis = viewModel.analysis {
                analysisContent(analysis)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "chart.pie")
                        .font(.system(size: 36))
                        .foregroundStyle(.secondary)
                    Text("输入目录后点击扫描，或留空分析全盘")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 260)
            }
        }
        .padding(20)
        .navigationTitle("磁盘分析")
    }

    private func runScan() {
        Task { await viewModel.scan(cli: cli, path: path) }
    }

    private func analysisContent(_ analysis: DiskAnalysis) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                scanStatusBanner(analysis.scanStatus)
                HStack(spacing: 24) {
                    Text("路径 \(analysis.path ?? "—")")
                    Text("总计 \(Formatters.bytes(analysis.totalSize))")
                    Text("文件数 \(analysis.totalFiles ?? 0)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                GroupBox("占用空间") {
                    VStack(spacing: 10) {
                        ForEach(Array((analysis.entries ?? []).enumerated()), id: \.offset) { _, entry in
                            entryRow(entry, total: analysis.totalSize ?? 0)
                        }
                        if (analysis.entries ?? []).isEmpty {
                            Text("没有扫描到条目").foregroundStyle(.secondary)
                        }
                    }
                    .padding(6)
                }

                GroupBox("大文件") {
                    VStack(spacing: 10) {
                        ForEach(Array((analysis.largeFiles ?? []).enumerated()), id: \.offset) { _, entry in
                            entryRow(entry, total: analysis.totalSize ?? 0)
                        }
                        if (analysis.largeFiles ?? []).isEmpty {
                            Text("没有发现大文件").foregroundStyle(.secondary)
                        }
                    }
                    .padding(6)
                }
            }
        }
    }

    @ViewBuilder
    private func scanStatusBanner(_ status: String?) -> some View {
        if status == "complete" {
            Label("扫描完整", systemImage: "checkmark.circle.fill")
                .foregroundStyle(.green)
                .font(.callout)
        } else if status == "partial" {
            Label("部分扫描：部分目录未读完，显示的大小可能偏小", systemImage: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
                .font(.callout)
        } else if status == "unavailable" {
            Label("无法读取：大小 0 不代表目录为空", systemImage: "xmark.octagon.fill")
                .foregroundStyle(.red)
                .font(.callout)
        }
    }

    private func entryRow(_ entry: DiskEntry, total: Int64) -> some View {
        let ratio = total > 0 ? min(max(Double(entry.size ?? 0) / Double(total), 0), 1) : 0
        return HStack(spacing: 12) {
            Image(systemName: entry.isDir == true ? "folder.fill" : "doc.fill")
                .foregroundStyle(entry.isDir == true ? .blue : .secondary)
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Text(entry.name ?? "—")
                        .lineLimit(1)
                    if entry.cleanable == true {
                        Text("可清理").font(.caption2).foregroundStyle(.green)
                    }
                    Spacer()
                    Text(Formatters.bytes(entry.size))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                ZStack(alignment: .leading) {
                    Capsule().fill(.quaternary).frame(height: 5)
                    Capsule().fill(Color.accentColor.opacity(0.8))
                        .frame(width: max(2, ratio * 320), height: 5)
                }
                Text(entry.path ?? "")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Button {
                NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: entry.path ?? "")])
            } label: {
                Image(systemName: "magnifyingglass")
            }
            .buttonStyle(.borderless)
            .help("在 Finder 中显示")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

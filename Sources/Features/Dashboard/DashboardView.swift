import SwiftUI

struct DashboardView: View {
    let cli: MoleCLI?
    let version: String

    @StateObject private var viewModel = DashboardViewModel()

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 18) {
                if let error = viewModel.errorMessage {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.circle.fill")
                        Text(error)
                        Spacer()
                    }
                    .font(.callout)
                    .foregroundStyle(.red)
                    .padding(12)
                    .background(Color.red.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                }

                if let snapshot = viewModel.snapshot {
                    header(snapshot)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 235), spacing: 14)], spacing: 14) {
                        healthCard(snapshot)
                        cpuCard(snapshot)
                        memoryCard(snapshot)
                        networkCard(snapshot)
                        thermalCard(snapshot)
                        processCard(snapshot)
                    }
                    disksSection(snapshot)
                    processesSection(snapshot)
                    footer(snapshot)
                } else if viewModel.isLoading {
                    ProgressView("正在读取系统状态…")
                        .frame(maxWidth: .infinity, minHeight: 200)
                } else {
                    VStack(spacing: 10) {
                        Image(systemName: "waveform.path.ecg")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                        Text("等待 Mole 返回状态数据")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 200)
                }
            }
            .padding(20)
        }
        .navigationTitle("状态仪表盘")
        .toolbar {
            ToolbarItem {
                Toggle("实时刷新", isOn: Binding(
                    get: { viewModel.autoRefresh },
                    set: { viewModel.setAutoRefresh($0) }
                ))
            }
            ToolbarItem {
                Button {
                    Task { await viewModel.refresh() }
                } label: {
                    Label("刷新", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isLoading)
            }
        }
        .task(id: version) {
            viewModel.configure(cli: cli)
            await viewModel.refresh()
        }
    }

    private func header(_ snapshot: StatusSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(snapshot.hardware?.model ?? snapshot.host ?? "本机")
                .font(.largeTitle.weight(.semibold))
            Text("\(snapshot.hardware?.cpuModel ?? "")  ·  \(snapshot.hardware?.totalRam ?? "")  ·  \(snapshot.hardware?.osVersion ?? snapshot.platform ?? "")")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text("已运行 \(snapshot.uptime ?? "—")  ·  \(snapshot.procs ?? 0) 个进程")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
    }

    private func healthCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "健康评分", systemImage: "heart.fill", accent: .pink) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(snapshot.healthScore ?? 0)")
                    .font(.system(size: 42, weight: .semibold))
                Text("/ 100").foregroundStyle(.secondary)
            }
            Text(snapshot.healthScoreMsg ?? "—")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    private func cpuCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "CPU", systemImage: "cpu", accent: .blue) {
            Text(Formatters.percent(snapshot.cpu?.usage))
                .font(.title2.weight(.semibold))
            Text("\(snapshot.cpu?.logicalCPU ?? 0) 核心 · P\(snapshot.cpu?.pCoreCount ?? 0) / E\(snapshot.cpu?.eCoreCount ?? 0)")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let cores = snapshot.cpu?.perCore, !cores.isEmpty {
                HStack(alignment: .bottom, spacing: 3) {
                    ForEach(cores.indices, id: \.self) { index in
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.blue.opacity(0.8))
                            .frame(height: max(3, CGFloat(min(max(cores[index], 0), 100)) / 100 * 32))
                    }
                }
                .frame(height: 34)
            }
        }
    }

    private func memoryCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "内存", systemImage: "memorychip", accent: .purple) {
            Text(Formatters.percent(snapshot.memory?.usedPercent))
                .font(.title2.weight(.semibold))
            Text("\(Formatters.bytes(snapshot.memory?.used)) / \(Formatters.bytes(snapshot.memory?.total))")
                .font(.caption)
                .foregroundStyle(.secondary)
            ProgressView(value: min(max((snapshot.memory?.usedPercent ?? 0) / 100, 0), 1))
                .tint(.purple)
            Text("压力 \(snapshot.memory?.pressure ?? "—") · 可用 \(Formatters.bytes(snapshot.memory?.available))")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func networkCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "网络", systemImage: "network", accent: .teal) {
            if let interface = snapshot.network?.first {
                Text("↓ \(Formatters.mbps(interface.rxRateMbs))")
                    .font(.title3.weight(.semibold))
                Text("↑ \(Formatters.mbps(interface.txRateMbs))")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("\(interface.name ?? "—")  ·  \(interface.ip ?? "无 IP")")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            } else {
                Text("无网络接口数据").foregroundStyle(.secondary)
            }
        }
    }

    private func thermalCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "温度与风扇", systemImage: "thermometer", accent: .orange) {
            Text(Formatters.temperature(snapshot.thermal?.cpuTemp))
                .font(.title2.weight(.semibold))
            Text("CPU 温度 · GPU \(Formatters.temperature(snapshot.thermal?.gpuTemp))")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text("风扇 \(snapshot.thermal?.fanSpeed ?? 0) RPM · \(snapshot.thermal?.fanCount ?? 0) 个")
                .font(.caption2)
                .foregroundStyle(.tertiary)
        }
    }

    private func processCard(_ snapshot: StatusSnapshot) -> some View {
        MetricCard(title: "进程", systemImage: "gearshape.2", accent: .indigo) {
            Text("\(snapshot.procs ?? 0)")
                .font(.title2.weight(.semibold))
            Text("僵尸进程 \(snapshot.zombieCount ?? 0)")
                .font(.caption)
                .foregroundStyle((snapshot.zombieCount ?? 0) > 0 ? .orange : .secondary)
            if snapshot.processStale == true {
                Text("进程采样较旧，数据可能滞后")
                    .font(.caption2)
                    .foregroundStyle(.orange)
            }
        }
    }

    private func disksSection(_ snapshot: StatusSnapshot) -> some View {
        GroupBox("磁盘") {
            VStack(spacing: 12) {
                ForEach(Array((snapshot.disks ?? []).enumerated()), id: \.offset) { _, disk in
                    HStack(spacing: 12) {
                        Image(systemName: disk.external == true ? "externaldrive" : "internaldrive")
                            .foregroundStyle(.secondary)
                        VStack(alignment: .leading, spacing: 5) {
                            HStack {
                                Text(disk.mount ?? "—")
                                    .font(.callout.weight(.medium))
                                if disk.external == true {
                                    Text("外置").font(.caption2).foregroundStyle(.teal)
                                }
                                Spacer()
                                Text("\(Formatters.bytes(disk.used)) / \(Formatters.bytes(disk.total))")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            ProgressView(value: min(max((disk.usedPercent ?? 0) / 100, 0), 1))
                            HStack {
                                Text(Formatters.percent(disk.usedPercent))
                                Text("SMART \(disk.smartStatus ?? "—")")
                                Text("可清理 \(Formatters.bytes(disk.purgeable))")
                            }
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
    }

    private func processesSection(_ snapshot: StatusSnapshot) -> some View {
        GroupBox("高占用进程") {
            VStack(spacing: 8) {
                ForEach(Array((snapshot.topProcesses ?? []).prefix(8).enumerated()), id: \.offset) { _, process in
                    HStack {
                        Text(process.name ?? process.command ?? "未知进程")
                            .lineLimit(1)
                        Text("PID \(process.pid ?? 0)")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                        Spacer()
                        Text(Formatters.percent(process.cpu))
                            .font(.callout.monospacedDigit())
                        Text(Formatters.bytes(process.memoryBytes))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .frame(width: 80, alignment: .trailing)
                    }
                }
                if (snapshot.topProcesses ?? []).isEmpty {
                    Text("暂无进程数据").foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(6)
        }
    }

    private func footer(_ snapshot: StatusSnapshot) -> some View {
        Text("采样时间：\(snapshot.collectedAt ?? "—")")
            .font(.caption2)
            .foregroundStyle(.tertiary)
            .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

private struct MetricCard<Content: View>: View {
    let title: String
    let systemImage: String
    let accent: Color
    let content: Content

    init(title: String, systemImage: String, accent: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.systemImage = systemImage
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Label(title, systemImage: systemImage)
                .font(.headline)
                .foregroundStyle(accent)
            content
            Spacer(minLength: 0)
        }
        .padding(15)
        .frame(maxWidth: .infinity, minHeight: 158, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.quaternary))
    }
}

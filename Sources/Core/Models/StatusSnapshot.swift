import Foundation

struct StatusSnapshot: Decodable {
    let collectedAt: String?
    let host: String?
    let platform: String?
    let uptime: String?
    let uptimeSeconds: Int?
    let procs: Int?
    let hardware: HardwareInfo?
    let healthScore: Int?
    let healthScoreMsg: String?
    let cpu: CPUInfo?
    let memory: MemoryInfo?
    let disks: [DiskInfo]?
    let diskIO: DiskIOInfo?
    let network: [NetworkInfo]?
    let thermal: ThermalInfo?
    let topProcesses: [TopProcess]?
    let zombieCount: Int?
    let processStale: Bool?
    let processWatch: ProcessWatch?

    init(collectedAt: String?, host: String?, platform: String?, uptime: String?, uptimeSeconds: Int?, procs: Int?, hardware: HardwareInfo?, healthScore: Int?, healthScoreMsg: String?, cpu: CPUInfo?, memory: MemoryInfo?, disks: [DiskInfo]?, diskIO: DiskIOInfo?, network: [NetworkInfo]?, thermal: ThermalInfo?, topProcesses: [TopProcess]?, zombieCount: Int?, processStale: Bool?, processWatch: ProcessWatch?) {
        self.collectedAt = collectedAt
        self.host = host
        self.platform = platform
        self.uptime = uptime
        self.uptimeSeconds = uptimeSeconds
        self.procs = procs
        self.hardware = hardware
        self.healthScore = healthScore
        self.healthScoreMsg = healthScoreMsg
        self.cpu = cpu
        self.memory = memory
        self.disks = disks
        self.diskIO = diskIO
        self.network = network
        self.thermal = thermal
        self.topProcesses = topProcesses
        self.zombieCount = zombieCount
        self.processStale = processStale
        self.processWatch = processWatch
    }

    func merged(with base: StatusSnapshot) -> StatusSnapshot {
        func pick<T>(_ newer: T?, _ older: T?) -> T? { newer ?? older }
        func nonEmpty(_ value: String?) -> Bool { !(value?.isEmpty ?? true) }

        let oldHardware = base.hardware
        let newHardware = hardware
        let mergedHardware = HardwareInfo(
            model: nonEmpty(newHardware?.model) ? newHardware?.model : oldHardware?.model,
            cpuModel: nonEmpty(newHardware?.cpuModel) ? newHardware?.cpuModel : oldHardware?.cpuModel,
            totalRam: nonEmpty(newHardware?.totalRam) ? newHardware?.totalRam : oldHardware?.totalRam,
            diskSize: nonEmpty(newHardware?.diskSize) ? newHardware?.diskSize : oldHardware?.diskSize,
            osVersion: nonEmpty(newHardware?.osVersion) ? newHardware?.osVersion : oldHardware?.osVersion,
            refreshRate: nonEmpty(newHardware?.refreshRate) ? newHardware?.refreshRate : oldHardware?.refreshRate
        )
        let thermalIsEmpty = (thermal?.cpuTemp ?? 0) == 0 && (thermal?.fanSpeed ?? 0) == 0

        return StatusSnapshot(
            collectedAt: pick(collectedAt, base.collectedAt),
            host: pick(host, base.host),
            platform: nonEmpty(platform) ? platform : base.platform,
            uptime: pick(uptime, base.uptime),
            uptimeSeconds: pick(uptimeSeconds, base.uptimeSeconds),
            procs: pick(procs, base.procs),
            hardware: mergedHardware,
            healthScore: pick(healthScore, base.healthScore),
            healthScoreMsg: pick(healthScoreMsg, base.healthScoreMsg),
            cpu: pick(cpu, base.cpu),
            memory: pick(memory, base.memory),
            disks: pick(disks, base.disks),
            diskIO: pick(diskIO, base.diskIO),
            network: pick(network, base.network),
            thermal: thermalIsEmpty ? base.thermal : thermal,
            topProcesses: (topProcesses?.isEmpty == false ? topProcesses : base.topProcesses),
            zombieCount: pick(zombieCount, base.zombieCount),
            processStale: pick(processStale, base.processStale),
            processWatch: pick(processWatch, base.processWatch)
        )
    }

    enum CodingKeys: String, CodingKey {
        case collectedAt = "collected_at"
        case host, platform, uptime
        case uptimeSeconds = "uptime_seconds"
        case procs, hardware
        case healthScore = "health_score"
        case healthScoreMsg = "health_score_msg"
        case cpu, memory, disks
        case diskIO = "disk_io"
        case network, thermal
        case topProcesses = "top_processes"
        case zombieCount = "zombie_count"
        case processStale = "process_stale"
        case processWatch = "process_watch"
    }
}

struct HardwareInfo: Decodable {
    let model: String?
    let cpuModel: String?
    let totalRam: String?
    let diskSize: String?
    let osVersion: String?
    let refreshRate: String?

    enum CodingKeys: String, CodingKey {
        case model
        case cpuModel = "cpu_model"
        case totalRam = "total_ram"
        case diskSize = "disk_size"
        case osVersion = "os_version"
        case refreshRate = "refresh_rate"
    }
}

struct CPUInfo: Decodable {
    let usage: Double?
    let perCore: [Double]?
    let perCoreEstimated: Bool?
    let load1: Double?
    let load5: Double?
    let load15: Double?
    let coreCount: Int?
    let logicalCPU: Int?
    let pCoreCount: Int?
    let eCoreCount: Int?

    enum CodingKeys: String, CodingKey {
        case usage
        case perCore = "per_core"
        case perCoreEstimated = "per_core_estimated"
        case load1, load5, load15
        case coreCount = "core_count"
        case logicalCPU = "logical_cpu"
        case pCoreCount = "p_core_count"
        case eCoreCount = "e_core_count"
    }
}

struct MemoryInfo: Decodable {
    let used: Int64?
    let total: Int64?
    let available: Int64?
    let usedPercent: Double?
    let swapUsed: Int64?
    let swapTotal: Int64?
    let cached: Int64?
    let pressure: String?

    enum CodingKeys: String, CodingKey {
        case used, total, available, cached, pressure
        case usedPercent = "used_percent"
        case swapUsed = "swap_used"
        case swapTotal = "swap_total"
    }
}

struct DiskInfo: Decodable {
    let mount: String?
    let device: String?
    let used: Int64?
    let total: Int64?
    let usedPercent: Double?
    let fstype: String?
    let external: Bool?
    let smartStatus: String?
    let purgeable: Int64?

    enum CodingKeys: String, CodingKey {
        case mount, device, used, total, fstype, external, purgeable
        case usedPercent = "used_percent"
        case smartStatus = "smart_status"
    }
}

struct DiskIOInfo: Decodable {
    let readRate: Double?
    let writeRate: Double?

    enum CodingKeys: String, CodingKey {
        case readRate = "read_rate"
        case writeRate = "write_rate"
    }
}

struct NetworkInfo: Decodable {
    let name: String?
    let rxRateMbs: Double?
    let txRateMbs: Double?
    let ip: String?

    enum CodingKeys: String, CodingKey {
        case name, ip
        case rxRateMbs = "rx_rate_mbs"
        case txRateMbs = "tx_rate_mbs"
    }
}

struct ThermalInfo: Decodable {
    let cpuTemp: Double?
    let gpuTemp: Double?
    let batteryTemp: Double?
    let fanSpeed: Int?
    let fanCount: Int?

    enum CodingKeys: String, CodingKey {
        case cpuTemp = "cpu_temp"
        case gpuTemp = "gpu_temp"
        case batteryTemp = "battery_temp"
        case fanSpeed = "fan_speed"
        case fanCount = "fan_count"
    }
}

struct TopProcess: Decodable {
    let pid: Int?
    let ppid: Int?
    let name: String?
    let command: String?
    let cpu: Double?
    let memory: Double?
    let memoryBytes: Int64?

    enum CodingKeys: String, CodingKey {
        case pid, ppid, name, command, cpu, memory
        case memoryBytes = "memory_bytes"
    }
}

struct ProcessWatch: Decodable {
    let enabled: Bool?
    let cpuThreshold: Double?
    let window: String?

    enum CodingKeys: String, CodingKey {
        case enabled, window
        case cpuThreshold = "cpu_threshold"
    }
}

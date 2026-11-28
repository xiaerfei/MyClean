import Foundation

final class StatusStream {
    private var process: Process?
    private var pipe: Pipe?
    private var buffer = Data()
    private let decoder = JSONDecoder()

    var onSnapshot: ((StatusSnapshot) -> Void)?
    var onError: ((String) -> Void)?

    func start(cli: MoleCLI, interval: Int = 2) throws {
        stop()
        buffer = Data()

        let process = Process()
        process.executableURL = cli.executableURL
        process.arguments = ["status", "--watch", "--interval", "\(interval)s"]

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = pipe

        pipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard !data.isEmpty, let self else { return }
            self.buffer.append(data)

            while let newline = self.buffer.firstRange(of: Data([0x0A])) {
                let lineData = self.buffer[self.buffer.startIndex..<newline.lowerBound]
                self.buffer.removeSubrange(self.buffer.startIndex..<newline.upperBound)
                guard let line = String(data: lineData, encoding: .utf8)?
                        .trimmingCharacters(in: .whitespacesAndNewlines),
                      !line.isEmpty else { continue }
                if let snapshot = try? self.decoder.decode(StatusSnapshot.self, from: Data(line.utf8)) {
                    DispatchQueue.main.async { self.onSnapshot?(snapshot) }
                }
            }
        }

        process.terminationHandler = { [weak self] terminated in
            guard let self else { return }
            DispatchQueue.main.async {
                self.process = nil
                self.pipe?.fileHandleForReading.readabilityHandler = nil
                self.pipe = nil
                if terminated.terminationStatus != 0 {
                    self.onError?("状态监控进程退出（\(terminated.terminationStatus)）")
                }
            }
        }

        do {
            try process.run()
        } catch {
            throw MoleCLIError(message: "启动状态监控失败：\(error.localizedDescription)")
        }
        self.process = process
        self.pipe = pipe
    }

    func stop() {
        let running = process
        process = nil
        pipe?.fileHandleForReading.readabilityHandler = nil
        pipe = nil
        buffer = Data()
        if running?.isRunning == true {
            running?.terminate()
        }
    }

    deinit {
        stop()
    }
}

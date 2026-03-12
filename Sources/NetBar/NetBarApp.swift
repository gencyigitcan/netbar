import SwiftUI
import ServiceManagement
import Darwin
import Foundation
import AppKit

@main
struct NetBarApp: App {
    @StateObject private var autoLaunchManager = AutoLaunchManager()
    @StateObject private var networkMonitor = NetworkMonitor()
    
    // Uygulama genelinde State paylaşımı için UserDefaults keyi
    @AppStorage("displayStyle") private var displayStyle: DisplayStyle = .classic
    
    var body: some Scene {
        MenuBarExtra {
            // Animasyon katmanı ve stil değiştirici
            Group {
                Text("Stil Seçimi:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                Button(action: { setStyle(.classic) }) {
                    HStack {
                        Text("Klasik (D: 10 U: 5)")
                        if displayStyle == .classic { Image(systemName: "checkmark") }
                    }
                }
                
                Button(action: { setStyle(.emoji) }) {
                    HStack {
                        Text("Emojili (⬇️ 10 ⬆️ 5)")
                        if displayStyle == .emoji { Image(systemName: "checkmark") }
                    }
                }
                
                Button(action: { setStyle(.arrows) }) {
                    HStack {
                        Text("Sembol (↓ 10 ↑ 5)")
                        if displayStyle == .arrows { Image(systemName: "checkmark") }
                    }
                }
            }
            
            Divider()
            
            // Toggle doğrudan @StateObject üzerinden çalışıyor
            Toggle("Mac Açılışında Başlat", isOn: Binding(
                get: { autoLaunchManager.isAutoLaunchEnabled },
                set: { newValue in
                    autoLaunchManager.toggleAutoLaunch(enabled: newValue)
                }
            ))
            
            Divider()
            
            Button("NetBar'dan Çık") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q", modifiers: .command)
            
        } label: {
            Text(networkMonitor.menuBarText)
                .monospacedDigit()
        }
    }
    
    private func setStyle(_ style: DisplayStyle) {
        displayStyle = style
        networkMonitor.currentStyle = style
    }
}

enum DisplayStyle: String, CaseIterable {
    case classic, emoji, arrows
}

// MARK: - Launch at Login Yöneticisi
class AutoLaunchManager: ObservableObject {
    @Published var isAutoLaunchEnabled: Bool = false
    
    init() {
        self.isAutoLaunchEnabled = SMAppService.mainApp.status == .enabled
    }
    
    func toggleAutoLaunch(enabled: Bool) {
        do {
            if enabled {
                guard SMAppService.mainApp.status != .enabled else { return }
                try SMAppService.mainApp.register()
                self.isAutoLaunchEnabled = true
            } else {
                try SMAppService.mainApp.unregister()
                self.isAutoLaunchEnabled = false
            }
        } catch {
            print("AutoLaunch Error: \(error)")
            self.isAutoLaunchEnabled = SMAppService.mainApp.status == .enabled
        }
    }
}

// MARK: - Ağ İstatistik & Ping Yöneticisi
class NetworkMonitor: ObservableObject {
    @Published var menuBarText: String = "Yükleniyor..."
    
    // UserDefaults'tan başlangıç okumasını UserDefaults(suiteName:) ile bağlamak gerekebilir, global olanı okur.
    var currentStyle: DisplayStyle {
        didSet {
            UserDefaults.standard.set(currentStyle.rawValue, forKey: "displayStyle")
            updateMenuBarText()
        }
    }
    
    private var downloadSpeedStr: String = "0"
    private var uploadSpeedStr: String = "0"
    private var pingStr: String = "-"
    
    private var timer: Timer?
    private var pingTimer: Timer?
    private var lastRxBytes: UInt64 = 0
    private var lastTxBytes: UInt64 = 0
    
    init() {
        // Init sırasında AppStorage değerini UserDefaults'tan düz oku
        let savedStyleString = UserDefaults.standard.string(forKey: "displayStyle") ?? DisplayStyle.classic.rawValue
        self.currentStyle = DisplayStyle(rawValue: savedStyleString) ?? .classic
        
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.measureSpeed()
        }
        RunLoop.current.add(timer!, forMode: .common)
        
        pingTimer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.measurePing()
        }
        RunLoop.current.add(pingTimer!, forMode: .common)
        
        measurePing()
        updateMenuBarText()
    }
    
    private func updateMenuBarText() {
        switch currentStyle {
        case .classic:
            self.menuBarText = "D: \(downloadSpeedStr)  U: \(uploadSpeedStr)  P: \(pingStr)"
        case .emoji:
            self.menuBarText = "⬇️ \(downloadSpeedStr)  ⬆️ \(uploadSpeedStr)  🏓 \(pingStr)"
        case .arrows:
            self.menuBarText = "↓ \(downloadSpeedStr)  ↑ \(uploadSpeedStr)  ⏱ \(pingStr)"
        }
    }
    
    private func measureSpeed() {
        var currentRxBytes: UInt64 = 0
        var currentTxBytes: UInt64 = 0
        
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else { return }
        defer { freeifaddrs(ifaddr) }
        
        var pointer = ifaddr
        while let ptr = pointer {
            let interface = ptr.pointee
            let name = String(cString: interface.ifa_name)
            let family = interface.ifa_addr.pointee.sa_family
            
            if family == UInt8(AF_LINK) && name.hasPrefix("en") {
                if let data = interface.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                    currentRxBytes += UInt64(networkData.ifi_ibytes)
                    currentTxBytes += UInt64(networkData.ifi_obytes)
                }
            }
            pointer = interface.ifa_next
        }
        
        if lastRxBytes == 0 && lastTxBytes == 0 {
            lastRxBytes = currentRxBytes
            lastTxBytes = currentTxBytes
            return
        }
        
        let rxDelta = currentRxBytes >= lastRxBytes ? currentRxBytes - lastRxBytes : 0
        let txDelta = currentTxBytes >= lastTxBytes ? currentTxBytes - lastTxBytes : 0
        
        DispatchQueue.main.async {
            self.downloadSpeedStr = self.format(bytes: rxDelta)
            self.uploadSpeedStr = self.format(bytes: txDelta)
            self.updateMenuBarText()
        }
        
        lastRxBytes = currentRxBytes
        lastTxBytes = currentTxBytes
    }
    
    private func format(bytes: UInt64) -> String {
        let kb = Double(bytes) / 1024.0
        if kb >= 1024 {
            let mb = kb / 1024.0
            return String(format: "%.1fM", mb)
        }
        return String(format: "%.0fK", kb)
    }
    
    private func measurePing() {
        let process = Process()
        let pipe = Pipe()
        
        process.executableURL = URL(fileURLWithPath: "/sbin/ping")
        process.arguments = ["-c", "1", "-W", "1", "1.1.1.1"]
        process.standardOutput = pipe
        
        do {
            try process.run()
            process.terminationHandler = { [weak self] _ in
                let data = pipe.fileHandleForReading.readDataToEndOfFile()
                guard let output = String(data: data, encoding: .utf8) else { return }
                
                if let range = output.range(of: "time="),
                   let msRange = output[range.upperBound...].range(of: " ms") {
                    
                    let timeStr = String(output[range.upperBound..<msRange.lowerBound])
                    
                    DispatchQueue.main.async {
                        if let timeDouble = Double(timeStr) {
                            self?.pingStr = String(format: "%.0f", timeDouble)
                            self?.updateMenuBarText()
                        }
                    }
                } else {
                    DispatchQueue.main.async {
                        self?.pingStr = "-"
                        self?.updateMenuBarText()
                    }
                }
            }
        } catch {
            print("Ping run error: \(error)")
        }
    }
}

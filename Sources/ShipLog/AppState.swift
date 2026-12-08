import AppKit
import Combine
import Foundation
import ServiceManagement

@MainActor
final class AppState: ObservableObject {
    private static let foldersKey = "ShipLog.watchedFolders"

    @Published var watchedFolders: [String] {
        didSet {
            UserDefaults.standard.set(watchedFolders, forKey: Self.foldersKey)
        }
    }

    @Published var selectedRange: TimeRange = .today {
        didSet {
            refresh()
        }
    }

    @Published var snapshot: ActivitySnapshot = .empty(range: .today)
    @Published var todayCommitCount: Int = 0
    @Published var isScanning: Bool = false
    @Published var showingSettings: Bool = false
    @Published var copiedFeedback: Bool = false
    @Published var demoMode: Bool = false {
        didSet {
            refresh()
        }
    }
    @Published var launchAtLogin: Bool = false {
        didSet {
            guard !isUpdatingLaunchAtLogin else { return }
            setLaunchAtLogin(launchAtLogin)
        }
    }

    private var isUpdatingLaunchAtLogin = false
    private let scanner = GitScanner()
    private var refreshTimer: Timer?
    private var scanGeneration = 0
    private var hasPendingRefresh = false

    init() {
        if let saved = UserDefaults.standard.stringArray(forKey: Self.foldersKey), !saved.isEmpty {
            self.watchedFolders = saved
        } else {
            self.watchedFolders = Self.defaultFolders()
        }
        self.isUpdatingLaunchAtLogin = true
        self.launchAtLogin = (SMAppService.mainApp.status == .enabled)
        self.isUpdatingLaunchAtLogin = false
        refresh()
        startAutoRefresh()
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            isUpdatingLaunchAtLogin = true
            launchAtLogin = (SMAppService.mainApp.status == .enabled)
            isUpdatingLaunchAtLogin = false
        }
    }

    private static func defaultFolders() -> [String] {
        let fm = FileManager.default
        let candidates = ["~/Projects", "~/Developer", "~/Code", "~/Workspace", "~/Desktop"]
        let existing = candidates.filter { path in
            let expanded = (path as NSString).expandingTildeInPath
            var isDir: ObjCBool = false
            return fm.fileExists(atPath: expanded, isDirectory: &isDir) && isDir.boolValue
        }
        return existing.isEmpty ? ["~"] : existing
    }

    private func startAutoRefresh() {
        refreshTimer = Timer.scheduledTimer(withTimeInterval: 300, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func refresh() {
        // Any scan already in flight is superseded and must not overwrite newer state
        scanGeneration += 1
        let generation = scanGeneration

        if demoMode {
            snapshot = .demo(range: selectedRange)
            todayCommitCount = ActivitySnapshot.demo(range: .today).totalCommits
            isScanning = false
            return
        }

        // A scan is running: remember the request and run it again once that scan finishes
        guard !isScanning else {
            hasPendingRefresh = true
            return
        }
        isScanning = true

        let folders = watchedFolders
        let range = selectedRange
        let scanner = self.scanner

        Task.detached(priority: .userInitiated) {
            let result = scanner.scan(folders: folders, range: range)
            let todayCount: Int
            if range == .today {
                todayCount = result.totalCommits
            } else {
                todayCount = scanner.scan(folders: folders, range: .today).totalCommits
            }

            await MainActor.run { [weak self] in
                guard let self else { return }
                let isCurrent = generation == self.scanGeneration
                if isCurrent || self.hasPendingRefresh {
                    self.isScanning = false
                }
                if isCurrent {
                    self.snapshot = result
                    self.todayCommitCount = todayCount
                }
                if self.hasPendingRefresh {
                    self.hasPendingRefresh = false
                    self.refresh()
                }
            }
        }
    }

    func addFolder() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.prompt = "Watch Folder"
        panel.message = "Choose a folder containing your Git projects"

        if panel.runModal() == .OK, let url = panel.url {
            let path = (url.path as NSString).abbreviatingWithTildeInPath
            if !watchedFolders.contains(path) {
                watchedFolders.append(path)
                refresh()
            }
        }
    }

    func removeFolder(_ folder: String) {
        watchedFolders.removeAll { $0 == folder }
        refresh()
    }

    func openInFinder(_ path: String) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
    }

    func copySummary() {
        let text = snapshot.shareableSummary()
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        copiedFeedback = true
        Task {
            try? await Task.sleep(for: .seconds(1.8))
            copiedFeedback = false
        }
    }
}

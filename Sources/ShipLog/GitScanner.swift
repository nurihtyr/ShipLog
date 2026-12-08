import Foundation

struct GitScanner: Sendable {
    private static let ignoredDirNames: Set<String> = [
        "node_modules", ".build", "DerivedData", "Pods", ".venv", "venv",
        "dist", "build", "target", ".next", ".nuxt", ".cache", "Library",
        ".Trash", "Applications"
    ]

    func scan(folders: [String], range: TimeRange) -> ActivitySnapshot {
        let repoPaths = discoverRepos(in: folders)
        guard !repoPaths.isEmpty else {
            return .empty(range: range, scannedRepos: 0)
        }

        let sinceDate = range.sinceDate
        let streakSince = Calendar.current.date(byAdding: .day, value: -90, to: Date()) ?? sinceDate

        var commits: [CommitRecord] = []
        var activeDayKeys: Set<String> = []
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "yyyy-MM-dd"

        for repoPath in repoPaths {
            let repoName = URL(fileURLWithPath: repoPath).lastPathComponent
            let repoCommits = fetchCommits(repoPath: repoPath, repoName: repoName, since: sinceDate)
            commits.append(contentsOf: repoCommits)

            let streakDates = fetchCommitDays(repoPath: repoPath, since: streakSince)
            for key in streakDates {
                activeDayKeys.insert(key)
            }
        }

        let streak = computeStreak(dayKeys: activeDayKeys, formatter: dayFormatter)

        guard !commits.isEmpty else {
            var empty = ActivitySnapshot.empty(range: range, scannedRepos: repoPaths.count)
            if streak > 0 {
                empty = ActivitySnapshot(
                    range: range,
                    totalCommits: 0,
                    activeRepos: 0,
                    scannedRepos: repoPaths.count,
                    insertions: 0,
                    deletions: 0,
                    filesChanged: 0,
                    hourlyCounts: Array(repeating: 0, count: 24),
                    peakHour: nil,
                    peakHourCommits: 0,
                    longestFlowMinutes: 0,
                    currentStreakDays: streak,
                    mvpRepo: nil,
                    repos: [],
                    persona: BuilderPersona(
                        title: "Streak Alive",
                        subtitle: "\(streak)-day streak active. Ready for today's first ship.",
                        symbol: "flame.fill"
                    ),
                    generatedAt: Date()
                )
            }
            return empty
        }

        var hourly = Array(repeating: 0, count: 24)
        var totalInsertions = 0
        var totalDeletions = 0
        var totalFiles = 0
        var grouped: [String: [CommitRecord]] = [:]

        let cal = Calendar.current
        for c in commits {
            let hour = cal.component(.hour, from: c.date)
            if hour >= 0 && hour < 24 {
                hourly[hour] += 1
            }
            totalInsertions += c.insertions
            totalDeletions += c.deletions
            totalFiles += c.filesChanged
            grouped[c.repoPath, default: []].append(c)
        }

        var peakHour: Int? = nil
        var peakCommits = 0
        for (h, count) in hourly.enumerated() where count > peakCommits {
            peakCommits = count
            peakHour = h
        }

        let totalCommits = commits.count
        let repoSummaries: [RepoSummary] = grouped.compactMap { (path, items) in
            guard let latest = items.max(by: { $0.date < $1.date }) else { return nil }
            let ins = items.reduce(0) { $0 + $1.insertions }
            let del = items.reduce(0) { $0 + $1.deletions }
            let files = items.reduce(0) { $0 + $1.filesChanged }
            return RepoSummary(
                name: latest.repoName,
                path: path,
                commitCount: items.count,
                insertions: ins,
                deletions: del,
                filesChanged: files,
                latestCommitMessage: latest.message,
                latestCommitDate: latest.date,
                share: Double(items.count) / Double(max(1, totalCommits))
            )
        }
        .sorted {
            if $0.commitCount != $1.commitCount { return $0.commitCount > $1.commitCount }
            return $0.latestCommitDate > $1.latestCommitDate
        }

        let longestFlow = computeLongestFlowMinutes(commits: commits)
        let persona = determinePersona(
            commits: commits,
            activeRepos: repoSummaries.count,
            insertions: totalInsertions,
            deletions: totalDeletions,
            peakHour: peakHour,
            longestFlowMinutes: longestFlow,
            streak: streak
        )

        return ActivitySnapshot(
            range: range,
            totalCommits: totalCommits,
            activeRepos: repoSummaries.count,
            scannedRepos: repoPaths.count,
            insertions: totalInsertions,
            deletions: totalDeletions,
            filesChanged: totalFiles,
            hourlyCounts: hourly,
            peakHour: peakHour,
            peakHourCommits: peakCommits,
            longestFlowMinutes: longestFlow,
            currentStreakDays: streak,
            mvpRepo: repoSummaries.first,
            repos: repoSummaries,
            persona: persona,
            generatedAt: Date()
        )
    }

    private func discoverRepos(in folders: [String]) -> [String] {
        let fm = FileManager.default
        var found: Set<String> = []

        for rawFolder in folders {
            let expanded = (rawFolder as NSString).expandingTildeInPath
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: expanded, isDirectory: &isDir), isDir.boolValue else { continue }
            scanDirectory(path: expanded, depth: 0, maxDepth: 3, fm: fm, found: &found)
        }

        return Array(found).sorted()
    }

    private func scanDirectory(path: String, depth: Int, maxDepth: Int, fm: FileManager, found: inout Set<String>) {
        let gitPath = (path as NSString).appendingPathComponent(".git")
        if fm.fileExists(atPath: gitPath) {
            found.insert(path)
            return
        }
        guard depth < maxDepth else { return }

        guard let entries = try? fm.contentsOfDirectory(atPath: path) else { return }
        for entry in entries {
            if entry.hasPrefix(".") || Self.ignoredDirNames.contains(entry) { continue }
            let child = (path as NSString).appendingPathComponent(entry)
            var isDir: ObjCBool = false
            if fm.fileExists(atPath: child, isDirectory: &isDir), isDir.boolValue {
                scanDirectory(path: child, depth: depth + 1, maxDepth: maxDepth, fm: fm, found: &found)
            }
        }
    }

    private func fetchCommits(repoPath: String, repoName: String, since: Date) -> [CommitRecord] {
        let isoSince = ISO8601DateFormatter().string(from: since)
        var args = [
            "log",
            "--no-merges",
            "--since=\(isoSince)",
            "--numstat",
            "--date=unix",
            "--pretty=format:===COMMIT===%n%H%n%at%n%s"
        ]
        if let email = userEmail(in: repoPath) {
            args.append("--author=\(email)")
        }
        let output = runGit(in: repoPath, args: args)
        guard !output.isEmpty else { return [] }

        let blocks = output.components(separatedBy: "===COMMIT===\n").dropFirst()
        var records: [CommitRecord] = []

        for block in blocks {
            let lines = block.components(separatedBy: .newlines)
            guard lines.count >= 3 else { continue }
            let hash = lines[0].trimmingCharacters(in: .whitespaces)
            guard let ts = TimeInterval(lines[1].trimmingCharacters(in: .whitespaces)) else { continue }
            let message = lines[2].trimmingCharacters(in: .whitespaces)

            var ins = 0
            var del = 0
            var files = 0

            if lines.count > 3 {
                for statLine in lines[3...] {
                    let trimmed = statLine.trimmingCharacters(in: .whitespaces)
                    if trimmed.isEmpty { continue }
                    let parts = trimmed.split(separator: "\t")
                    if parts.count >= 3 {
                        files += 1
                        if let added = Int(parts[0]) { ins += added }
                        if let removed = Int(parts[1]) { del += removed }
                    }
                }
            }

            records.append(CommitRecord(
                hash: hash,
                date: Date(timeIntervalSince1970: ts),
                message: message,
                repoName: repoName,
                repoPath: repoPath,
                insertions: ins,
                deletions: del,
                filesChanged: files
            ))
        }

        return records
    }

    private func fetchCommitDays(repoPath: String, since: Date) -> [String] {
        let isoSince = ISO8601DateFormatter().string(from: since)
        var args = ["log", "--no-merges", "--since=\(isoSince)", "--date=format:%Y-%m-%d", "--pretty=format:%ad"]
        if let email = userEmail(in: repoPath) {
            args.append("--author=\(email)")
        }
        let output = runGit(in: repoPath, args: args)
        guard !output.isEmpty else { return [] }
        return output.components(separatedBy: .newlines).filter { !$0.isEmpty }
    }

    private func userEmail(in repoPath: String) -> String? {
        let email = runGit(in: repoPath, args: ["config", "user.email"])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return email.isEmpty ? nil : email
    }

    private func computeStreak(dayKeys: Set<String>, formatter: DateFormatter) -> Int {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let todayKey = formatter.string(from: today)

        var startOffset = 0
        if !dayKeys.contains(todayKey) {
            // Allow yesterday to keep streak alive if today hasn't started yet
            guard let yesterday = cal.date(byAdding: .day, value: -1, to: today),
                  dayKeys.contains(formatter.string(from: yesterday)) else {
                return 0
            }
            startOffset = 1
        }

        var streak = 0
        var offset = startOffset
        while true {
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { break }
            if dayKeys.contains(formatter.string(from: day)) {
                streak += 1
                offset += 1
            } else {
                break
            }
        }
        return streak
    }

    private func computeLongestFlowMinutes(commits: [CommitRecord]) -> Int {
        let sorted = commits.map(\.date).sorted()
        guard let first = sorted.first else { return 0 }
        if sorted.count == 1 { return 15 }

        let maxGap: TimeInterval = 60 * 60 // 60 min between commits keeps flow alive
        var sessionStart = first
        var sessionEnd = first
        var bestMinutes = 15

        for date in sorted.dropFirst() {
            if date.timeIntervalSince(sessionEnd) <= maxGap {
                sessionEnd = date
            } else {
                let mins = max(15, Int(sessionEnd.timeIntervalSince(sessionStart) / 60) + 15)
                bestMinutes = max(bestMinutes, mins)
                sessionStart = date
                sessionEnd = date
            }
        }
        let finalMins = max(15, Int(sessionEnd.timeIntervalSince(sessionStart) / 60) + 15)
        return max(bestMinutes, finalMins)
    }

    private func determinePersona(
        commits: [CommitRecord],
        activeRepos: Int,
        insertions: Int,
        deletions: Int,
        peakHour: Int?,
        longestFlowMinutes: Int,
        streak: Int
    ) -> BuilderPersona {
        let lateNightCount = commits.filter {
            let h = Calendar.current.component(.hour, from: $0.date)
            return h >= 0 && h < 5
        }.count

        if activeRepos >= 4 {
            return BuilderPersona(
                title: "Multiverse Commander",
                subtitle: "Shipping across \(activeRepos) projects in parallel like it's nothing.",
                symbol: "sparkles"
            )
        }
        if lateNightCount >= 3 || (peakHour != nil && (peakHour! >= 23 || peakHour! <= 4)) {
            return BuilderPersona(
                title: "Night Architect",
                subtitle: "While the world sleeps, you're building the future.",
                symbol: "moon.stars.fill"
            )
        }
        if deletions > insertions && deletions >= 200 {
            return BuilderPersona(
                title: "Code Surgeon",
                subtitle: "Ruthless cleanup — \(deletions) lines trimmed with precision.",
                symbol: "scissors"
            )
        }
        if longestFlowMinutes >= 150 || commits.count >= 15 {
            return BuilderPersona(
                title: "Unstoppable Force",
                subtitle: "Pure momentum. Zero friction, maximum output.",
                symbol: "bolt.fill"
            )
        }
        if insertions >= 1000 {
            return BuilderPersona(
                title: "Heavy Builder",
                subtitle: "+\(insertions) lines shipped. Serious craftsmanship.",
                symbol: "hammer.fill"
            )
        }
        if streak >= 7 {
            return BuilderPersona(
                title: "Relentless",
                subtitle: "\(streak) days straight. Consistency beats everything.",
                symbol: "flame.fill"
            )
        }
        return BuilderPersona(
            title: "In The Zone",
            subtitle: "Steady shipping — every commit compounds.",
            symbol: "wand.and.stars"
        )
    }

    private func runGit(in directory: String, args: [String]) -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = args
        process.currentDirectoryURL = URL(fileURLWithPath: directory)

        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = Pipe()

        do {
            try process.run()
            let data = pipe.fileHandleForReading.readDataToEndOfFile()
            process.waitUntilExit()
            return String(data: data, encoding: .utf8) ?? ""
        } catch {
            return ""
        }
    }
}

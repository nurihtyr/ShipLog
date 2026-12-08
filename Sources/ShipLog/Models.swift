import Foundation

enum TimeRange: String, CaseIterable, Identifiable, Sendable {
    case today = "Today"
    case week = "This Week"
    case month = "This Month"

    var id: String { rawValue }

    var sinceDate: Date {
        let cal = Calendar.current
        let now = Date()
        switch self {
        case .today:
            return cal.startOfDay(for: now)
        case .week:
            return cal.date(byAdding: .day, value: -6, to: cal.startOfDay(for: now)) ?? now
        case .month:
            return cal.date(byAdding: .day, value: -29, to: cal.startOfDay(for: now)) ?? now
        }
    }
}

struct CommitRecord: Sendable {
    let hash: String
    let date: Date
    let message: String
    let repoName: String
    let repoPath: String
    let insertions: Int
    let deletions: Int
    let filesChanged: Int
}

struct RepoSummary: Identifiable, Sendable {
    var id: String { path }
    let name: String
    let path: String
    let commitCount: Int
    let insertions: Int
    let deletions: Int
    let filesChanged: Int
    let latestCommitMessage: String
    let latestCommitDate: Date
    let share: Double
}

struct BuilderPersona: Sendable {
    let title: String
    let subtitle: String
    let symbol: String
}

struct ActivitySnapshot: Sendable {
    let range: TimeRange
    let totalCommits: Int
    let activeRepos: Int
    let scannedRepos: Int
    let insertions: Int
    let deletions: Int
    let filesChanged: Int
    let hourlyCounts: [Int]
    let peakHour: Int?
    let peakHourCommits: Int
    let longestFlowMinutes: Int
    let currentStreakDays: Int
    let mvpRepo: RepoSummary?
    let repos: [RepoSummary]
    let persona: BuilderPersona
    let generatedAt: Date

    static func empty(range: TimeRange, scannedRepos: Int = 0) -> ActivitySnapshot {
        ActivitySnapshot(
            range: range,
            totalCommits: 0,
            activeRepos: 0,
            scannedRepos: scannedRepos,
            insertions: 0,
            deletions: 0,
            filesChanged: 0,
            hourlyCounts: Array(repeating: 0, count: 24),
            peakHour: nil,
            peakHourCommits: 0,
            longestFlowMinutes: 0,
            currentStreakDays: 0,
            mvpRepo: nil,
            repos: [],
            persona: BuilderPersona(
                title: "Calm Before the Storm",
                subtitle: "No commits logged yet — ready to ship.",
                symbol: "sparkles"
            ),
            generatedAt: Date()
        )
    }

    var formattedPeakHour: String {
        guard let hour = peakHour else { return "—" }
        return String(format: "%02d:00", hour)
    }

    var formattedFlow: String {
        guard longestFlowMinutes > 0 else { return "—" }
        let hours = longestFlowMinutes / 60
        let mins = longestFlowMinutes % 60
        if hours > 0 && mins > 0 {
            return "\(hours)h \(mins)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(mins)m"
        }
    }

    func shareableSummary() -> String {
        guard totalCommits > 0 else {
            return "ShipLog (\(range.rawValue)): Ready to build."
        }
        var lines: [String] = []
        lines.append("✦ ShipLog — \(range.rawValue) (\(persona.title))")
        lines.append("\(totalCommits) commits across \(activeRepos) \(activeRepos == 1 ? "project" : "projects") · +\(insertions) / -\(deletions) lines · \(filesChanged) files")
        if peakHour != nil {
            lines.append("Peak hour: \(formattedPeakHour) (\(peakHourCommits) commits) · Deep flow: \(formattedFlow)")
        }
        if currentStreakDays > 1 {
            lines.append("Streak: \(currentStreakDays) days straight")
        }
        if let mvp = mvpRepo {
            lines.append("MVP project: \(mvp.name) (\(mvp.commitCount) commits)")
        }
        return lines.joined(separator: "\n")
    }

    static func demo(range: TimeRange) -> ActivitySnapshot {
        let now = Date()
        switch range {
        case .today:
            let hourly = [2, 1, 0, 0, 0, 0, 0, 0, 0, 1, 2, 3, 1, 0, 2, 3, 2, 1, 0, 1, 2, 4, 6, 3]
            let repos: [RepoSummary] = [
                RepoSummary(name: "neural-canvas", path: "~/Projects/neural-canvas", commitCount: 11, insertions: 1420, deletions: 310, filesChanged: 19, latestCommitMessage: "feat: streaming multi-agent diff viewer", latestCommitDate: now.addingTimeInterval(-600), share: 0.33),
                RepoSummary(name: "claude-router", path: "~/Projects/claude-router", commitCount: 8, insertions: 680, deletions: 190, filesChanged: 12, latestCommitMessage: "perf: zero-latency fallback between models", latestCommitDate: now.addingTimeInterval(-2400), share: 0.24),
                RepoSummary(name: "pulse-api", path: "~/Projects/pulse-api", commitCount: 6, insertions: 510, deletions: 120, filesChanged: 9, latestCommitMessage: "fix: edge rate-limiter burst window", latestCommitDate: now.addingTimeInterval(-5400), share: 0.18),
                RepoSummary(name: "vibe-cli", path: "~/Projects/vibe-cli", commitCount: 5, insertions: 340, deletions: 85, filesChanged: 7, latestCommitMessage: "feat: auto-detect dirty repos on launch", latestCommitDate: now.addingTimeInterval(-9000), share: 0.15),
                RepoSummary(name: "landing-v3", path: "~/Projects/landing-v3", commitCount: 4, insertions: 290, deletions: 140, filesChanged: 6, latestCommitMessage: "polish: hero micro-interactions & dark mode", latestCommitDate: now.addingTimeInterval(-14000), share: 0.12)
            ]
            return ActivitySnapshot(
                range: .today,
                totalCommits: 34,
                activeRepos: 5,
                scannedRepos: 24,
                insertions: 3240,
                deletions: 845,
                filesChanged: 53,
                hourlyCounts: hourly,
                peakHour: 22,
                peakHourCommits: 6,
                longestFlowMinutes: 195,
                currentStreakDays: 18,
                mvpRepo: repos.first,
                repos: repos,
                persona: BuilderPersona(
                    title: "Multiverse Commander",
                    subtitle: "Shipping across 5 projects in parallel like it's nothing.",
                    symbol: "sparkles"
                ),
                generatedAt: now
            )

        case .week:
            let hourly = [8, 5, 2, 0, 0, 0, 0, 0, 2, 6, 11, 14, 9, 5, 10, 13, 12, 8, 4, 7, 12, 18, 24, 15]
            let repos: [RepoSummary] = [
                RepoSummary(name: "neural-canvas", path: "~/Projects/neural-canvas", commitCount: 54, insertions: 6820, deletions: 1940, filesChanged: 88, latestCommitMessage: "feat: streaming multi-agent diff viewer", latestCommitDate: now.addingTimeInterval(-600), share: 0.29),
                RepoSummary(name: "claude-router", path: "~/Projects/claude-router", commitCount: 41, insertions: 4120, deletions: 1120, filesChanged: 61, latestCommitMessage: "perf: zero-latency fallback between models", latestCommitDate: now.addingTimeInterval(-2400), share: 0.22),
                RepoSummary(name: "pulse-api", path: "~/Projects/pulse-api", commitCount: 33, insertions: 3190, deletions: 890, filesChanged: 44, latestCommitMessage: "fix: edge rate-limiter burst window", latestCommitDate: now.addingTimeInterval(-5400), share: 0.18),
                RepoSummary(name: "vibe-cli", path: "~/Projects/vibe-cli", commitCount: 28, insertions: 2450, deletions: 640, filesChanged: 37, latestCommitMessage: "feat: auto-detect dirty repos on launch", latestCommitDate: now.addingTimeInterval(-9000), share: 0.15),
                RepoSummary(name: "agent-memory", path: "~/Projects/agent-memory", commitCount: 19, insertions: 1890, deletions: 410, filesChanged: 25, latestCommitMessage: "feat: semantic context compaction", latestCommitDate: now.addingTimeInterval(-28000), share: 0.10),
                RepoSummary(name: "landing-v3", path: "~/Projects/landing-v3", commitCount: 10, insertions: 980, deletions: 520, filesChanged: 14, latestCommitMessage: "polish: hero micro-interactions & dark mode", latestCommitDate: now.addingTimeInterval(-14000), share: 0.06)
            ]
            return ActivitySnapshot(
                range: .week,
                totalCommits: 185,
                activeRepos: 11,
                scannedRepos: 24,
                insertions: 19450,
                deletions: 5520,
                filesChanged: 269,
                hourlyCounts: hourly,
                peakHour: 22,
                peakHourCommits: 24,
                longestFlowMinutes: 280,
                currentStreakDays: 18,
                mvpRepo: repos.first,
                repos: repos,
                persona: BuilderPersona(
                    title: "Unstoppable Force",
                    subtitle: "185 commits across 11 projects this week. Pure momentum.",
                    symbol: "bolt.fill"
                ),
                generatedAt: now
            )

        case .month:
            let hourly = [28, 19, 9, 3, 0, 0, 0, 1, 8, 22, 38, 49, 31, 19, 36, 44, 41, 29, 17, 25, 42, 61, 79, 52]
            let repos: [RepoSummary] = [
                RepoSummary(name: "neural-canvas", path: "~/Projects/neural-canvas", commitCount: 192, insertions: 24800, deletions: 7200, filesChanged: 290, latestCommitMessage: "feat: streaming multi-agent diff viewer", latestCommitDate: now.addingTimeInterval(-600), share: 0.29),
                RepoSummary(name: "claude-router", path: "~/Projects/claude-router", commitCount: 148, insertions: 16400, deletions: 4800, filesChanged: 210, latestCommitMessage: "perf: zero-latency fallback between models", latestCommitDate: now.addingTimeInterval(-2400), share: 0.23),
                RepoSummary(name: "pulse-api", path: "~/Projects/pulse-api", commitCount: 112, insertions: 11200, deletions: 3100, filesChanged: 154, latestCommitMessage: "fix: edge rate-limiter burst window", latestCommitDate: now.addingTimeInterval(-5400), share: 0.17),
                RepoSummary(name: "vibe-cli", path: "~/Projects/vibe-cli", commitCount: 94, insertions: 8900, deletions: 2400, filesChanged: 118, latestCommitMessage: "feat: auto-detect dirty repos on launch", latestCommitDate: now.addingTimeInterval(-9000), share: 0.14),
                RepoSummary(name: "agent-memory", path: "~/Projects/agent-memory", commitCount: 68, insertions: 6700, deletions: 1500, filesChanged: 89, latestCommitMessage: "feat: semantic context compaction", latestCommitDate: now.addingTimeInterval(-28000), share: 0.10),
                RepoSummary(name: "landing-v3", path: "~/Projects/landing-v3", commitCount: 39, insertions: 3400, deletions: 1900, filesChanged: 52, latestCommitMessage: "polish: hero micro-interactions & dark mode", latestCommitDate: now.addingTimeInterval(-14000), share: 0.06)
            ]
            return ActivitySnapshot(
                range: .month,
                totalCommits: 653,
                activeRepos: 19,
                scannedRepos: 24,
                insertions: 71400,
                deletions: 20900,
                filesChanged: 913,
                hourlyCounts: hourly,
                peakHour: 22,
                peakHourCommits: 79,
                longestFlowMinutes: 345,
                currentStreakDays: 18,
                mvpRepo: repos.first,
                repos: repos,
                persona: BuilderPersona(
                    title: "Night Architect",
                    subtitle: "653 commits across 19 repos. While the world sleeps, you ship.",
                    symbol: "moon.stars.fill"
                ),
                generatedAt: now
            )
        }
    }
}

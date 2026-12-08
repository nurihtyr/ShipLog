import SwiftUI

private struct LiquidGlassCard: ViewModifier {
    var cornerRadius: CGFloat = 14
    var interactive: Bool = false

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        if #available(macOS 26.0, *) {
            content
                .glassEffect(interactive ? .regular.interactive() : .regular, in: shape)
        } else {
            content
                .background(.ultraThinMaterial, in: shape)
                .overlay(
                    shape.stroke(
                        LinearGradient(
                            colors: [.white.opacity(0.28), .white.opacity(0.06), .clear],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                )
        }
    }
}

private extension View {
    func liquidGlassCard(cornerRadius: CGFloat = 14, interactive: Bool = false) -> some View {
        modifier(LiquidGlassCard(cornerRadius: cornerRadius, interactive: interactive))
    }
}

struct MenuBarView: View {
    @ObservedObject var state: AppState

    var body: some View {
        ZStack {
            // Subtle ambient glow so Liquid Glass refracts warm light
            RadialGradient(
                colors: [.orange.opacity(0.16), .pink.opacity(0.06), .clear],
                center: .topLeading,
                startRadius: 10,
                endRadius: 260
            )
            .ignoresSafeArea()

            VStack(spacing: 0) {
                header
                Divider().opacity(0.25)

                if state.showingSettings {
                    settingsView
                } else {
                    dashboardView
                }

                Divider().opacity(0.25)
                footer
            }
        }
        .frame(width: 384)
        .background(.ultraThinMaterial)
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 8) {
            HStack(spacing: 5) {
                Image(systemName: "sparkles")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.orange)
                Text("ShipLog")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .fixedSize()
            }

            Spacer()

            if !state.showingSettings {
                Picker("", selection: $state.selectedRange) {
                    Text("Today").tag(TimeRange.today)
                    Text("Week").tag(TimeRange.week)
                    Text("Month").tag(TimeRange.month)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .frame(width: 168)
                .controlSize(.small)
            }

            Button {
                state.refresh()
            } label: {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 11, weight: .semibold))
                    .rotationEffect(.degrees(state.isScanning ? 360 : 0))
                    .animation(state.isScanning ? .linear(duration: 0.8).repeatForever(autoreverses: false) : .default, value: state.isScanning)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .help("Refresh")

            Button {
                withAnimation(.easeInOut(duration: 0.15)) {
                    state.showingSettings.toggle()
                }
            } label: {
                Image(systemName: state.showingSettings ? "xmark.circle.fill" : "gearshape")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(state.showingSettings ? .primary : .secondary)
            .help("Watched Folders")
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Dashboard

    private var dashboardView: some View {
        ScrollView {
            VStack(spacing: 12) {
                personaCard
                statsRow
                hourlyChartCard
                impactStrip
                projectsSection
            }
            .padding(14)
        }
        .frame(height: 460)
    }

    private var personaCard: some View {
        let snap = state.snapshot
        return HStack(alignment: .top, spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [.orange.opacity(0.28), .pink.opacity(0.18)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 38, height: 38)
                Image(systemName: snap.persona.symbol)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.orange)
            }

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(snap.persona.title)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                    Spacer()
                    if snap.currentStreakDays > 0 {
                        HStack(spacing: 3) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 10))
                                .foregroundStyle(.orange)
                            Text("\(snap.currentStreakDays)d")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 2)
                        .background(.orange.opacity(0.16), in: Capsule())
                    }
                }
                Text(snap.persona.subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .liquidGlassCard(cornerRadius: 14)
    }

    private var statsRow: some View {
        let snap = state.snapshot
        return HStack(spacing: 8) {
            statTile(
                label: "COMMITS",
                value: "\(snap.totalCommits)",
                sub: "\(snap.activeRepos) \(snap.activeRepos == 1 ? "repo" : "repos")"
            )
            statTile(
                label: "PEAK HOUR",
                value: snap.formattedPeakHour,
                sub: snap.peakHour != nil ? "\(snap.peakHourCommits) commits" : "waiting"
            )
            statTile(
                label: "DEEP FLOW",
                value: snap.formattedFlow,
                sub: "longest run"
            )
        }
    }

    private func statTile(label: String, value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .tracking(0.6)
            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .monospacedDigit()
            Text(sub)
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .liquidGlassCard(cornerRadius: 12)
    }

    private var hourlyChartCard: some View {
        let snap = state.snapshot
        let maxCount = max(1, snap.hourlyCounts.max() ?? 1)

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("HOURLY RHYTHM")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .tracking(0.6)
                Spacer()
                if let peak = snap.peakHour {
                    Text(String(format: "Prime time %02d:00", peak))
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(.orange)
                }
            }

            HStack(alignment: .bottom, spacing: 3) {
                ForEach(0..<24, id: \.self) { hour in
                    let count = snap.hourlyCounts[hour]
                    let ratio = CGFloat(count) / CGFloat(maxCount)
                    let isPeak = snap.peakHour == hour && count > 0

                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(
                            isPeak
                                ? AnyShapeStyle(LinearGradient(colors: [.orange, .pink], startPoint: .bottom, endPoint: .top))
                                : AnyShapeStyle(count > 0 ? Color.orange.opacity(0.45) : Color.primary.opacity(0.08))
                        )
                        .frame(height: max(3, ratio * 38))
                        .frame(maxWidth: .infinity)
                        .help(String(format: "%02d:00 — %d commits", hour, count))
                }
            }
            .frame(height: 40, alignment: .bottom)

            HStack {
                Text("00:00")
                Spacer()
                Text("06:00")
                Spacer()
                Text("12:00")
                Spacer()
                Text("18:00")
                Spacer()
                Text("23:00")
            }
            .font(.system(size: 9, design: .monospaced))
            .foregroundStyle(.tertiary)
        }
        .padding(10)
        .liquidGlassCard(cornerRadius: 12)
    }

    private var impactStrip: some View {
        let snap = state.snapshot
        return HStack(spacing: 12) {
            HStack(spacing: 4) {
                Text("+\(snap.insertions.formatted())")
                    .foregroundStyle(.green)
                    .fontWeight(.semibold)
                Text("/")
                    .foregroundStyle(.tertiary)
                Text("-\(snap.deletions.formatted())")
                    .foregroundStyle(.red.opacity(0.85))
                    .fontWeight(.semibold)
                Text("lines")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Text("\(snap.filesChanged.formatted()) files")
                .foregroundStyle(.secondary)
            Text("·")
                .foregroundStyle(.tertiary)
            Text("\(snap.scannedRepos) scanned")
                .foregroundStyle(.tertiary)
        }
        .font(.system(size: 11, design: .rounded))
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .liquidGlassCard(cornerRadius: 10)
    }

    private var projectsSection: some View {
        let repos = state.snapshot.repos
        return VStack(alignment: .leading, spacing: 8) {
            Text("PROJECTS")
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.secondary)
                .tracking(0.6)

            if repos.isEmpty {
                Text("No commits in \(state.selectedRange.rawValue.lowercased()). Check Settings to add your project folders.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 8)
            } else {
                VStack(spacing: 6) {
                    ForEach(Array(repos.prefix(8).enumerated()), id: \.element.id) { index, repo in
                        repoRow(repo: repo, isMVP: index == 0)
                    }
                }
            }
        }
    }

    private func repoRow(repo: RepoSummary, isMVP: Bool) -> some View {
        Button {
            state.openInFinder(repo.path)
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 6) {
                    Text(repo.name)
                        .font(.system(size: 12.5, weight: .semibold, design: .rounded))
                        .lineLimit(1)

                    if isMVP {
                        Text("MVP")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1.5)
                            .background(.orange.opacity(0.16), in: Capsule())
                    }

                    Spacer()

                    Text("\(repo.commitCount)")
                        .font(.system(size: 11.5, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(.primary.opacity(0.08))
                        Capsule()
                            .fill(isMVP ? Color.orange : Color.accentColor.opacity(0.75))
                            .frame(width: max(6, geo.size.width * repo.share))
                    }
                }
                .frame(height: 4)

                Text(repo.latestCommitMessage)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            .padding(9)
            .liquidGlassCard(cornerRadius: 11, interactive: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Open \(repo.name) in Finder")
    }

    // MARK: - Settings

    private var settingsView: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Watched Folders")
                .font(.system(size: 13, weight: .semibold))
            Text("ShipLog scans local Git repositories inside these folders (up to 3 levels deep). Everything stays 100% offline on your Mac.")
                .font(.system(size: 11))
                .foregroundStyle(.secondary)

            VStack(spacing: 6) {
                ForEach(state.watchedFolders, id: \.self) { folder in
                    HStack {
                        Image(systemName: "folder.fill")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 11))
                        Text(folder)
                            .font(.system(size: 12, design: .monospaced))
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Button {
                            state.removeFolder(folder)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(.primary.opacity(0.05), in: RoundedRectangle(cornerRadius: 8))
                }
            }

            Button {
                state.addFolder()
            } label: {
                Label("Add Folder", systemImage: "plus")
                    .font(.system(size: 12, weight: .medium))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.small)

            Divider().opacity(0.4)

            Toggle(isOn: $state.launchAtLogin) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Launch at Login")
                        .font(.system(size: 12, weight: .medium))
                    Text("Start ShipLog automatically when your Mac boots.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)

            Toggle(isOn: $state.demoMode) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Preview Mode")
                        .font(.system(size: 12, weight: .medium))
                    Text("Show sample data instead of local Git history.")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
        }
        .padding(14)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Button {
                state.copySummary()
            } label: {
                Label(
                    state.copiedFeedback ? "Copied!" : "Copy Summary",
                    systemImage: state.copiedFeedback ? "checkmark" : "doc.on.doc"
                )
                .font(.system(size: 11.5, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(state.copiedFeedback ? .green : .secondary)

            Spacer()

            Button("Quit") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(.plain)
            .font(.system(size: 11.5))
            .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
    }
}

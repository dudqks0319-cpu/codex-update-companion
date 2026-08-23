import AppKit
import SwiftUI

struct CurrentVersionView: View {
    @ObservedObject var store: ReleaseStore
    var compact = false
    var openReleaseDetails: ((ReleaseItem) -> Void)?
    @State private var copiedUpdateCommand = false

    var body: some View {
        if compact {
            compactBody
        } else {
            detailedBody
        }
    }

    private var compactBody: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Label(L10n.t("version.simpleTitle"), systemImage: "checklist")
                    .font(.caption.weight(.semibold))

                Spacer()

                if store.isCheckingVersions {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.75)
                }

                Button {
                    Task { await store.refreshCurrentVersions() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .disabled(store.isCheckingVersions)
                .help(L10n.t("version.refreshHelp"))
            }

            VersionStatusRow(
                icon: "macwindow",
                title: L10n.t("version.simple.macApp"),
                status: macAppSimpleStatus.title,
                detail: macAppSimpleStatus.detail,
                tone: macAppSimpleStatus.tone,
                actionHint: latestMacAppDetailsRelease == nil ? nil : L10n.t("version.simple.openMacDetails"),
                action: latestMacAppDetailsRelease == nil ? nil : openLatestMacAppDetails
            )

            VersionStatusRow(
                icon: "terminal",
                title: L10n.t("version.simple.cli"),
                status: cliSimpleStatus.title,
                detail: cliSimpleStatus.detail,
                tone: cliSimpleStatus.tone
            )

            if shouldShowMacAppUpdateActions || shouldShowCLIUpdateActions {
                HStack(spacing: 10) {
                    if shouldShowMacAppUpdateActions {
                        Button {
                            openMacAppUpdate()
                        } label: {
                            Label(L10n.t("version.updateMacApp"), systemImage: "arrow.down.circle")
                        }
                    }

                    if shouldShowCLIUpdateActions {
                        Button {
                            copyCLIUpdateCommand()
                        } label: {
                            Label(
                                copiedUpdateCommand ? L10n.t("version.simple.commandCopied") : L10n.t("version.copyUpdateCommand"),
                                systemImage: copiedUpdateCommand ? "checkmark" : "doc.on.doc"
                            )
                        }
                    }
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }

            if let checkedAt = store.currentInstallation?.checkedAt {
                Text(L10n.t("version.checkedAt", ReleaseFormatters.dateTime.string(from: checkedAt)))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var detailedBody: some View {
        VStack(alignment: .leading, spacing: compact ? 8 : 10) {
            HStack(spacing: 8) {
                Label(L10n.t("version.title"), systemImage: "macwindow")
                    .font(compact ? .caption.weight(.semibold) : .headline)

                Spacer()

                if store.isCheckingVersions {
                    ProgressView()
                        .controlSize(.small)
                        .scaleEffect(0.75)
                }

                Button {
                    Task { await store.refreshCurrentVersions() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .disabled(store.isCheckingVersions)
                .help(L10n.t("version.refreshHelp"))
            }

            VersionLine(
                title: L10n.t("version.appDistribution"),
                value: store.currentInstallation?.appDisplayVersion ?? L10n.t("state.checking"),
                path: store.currentInstallation?.appPath,
                icon: "macwindow",
                note: macAppNote,
                noteTone: macAppNoteTone
            )

            VersionLine(
                title: L10n.t("version.relatedRelease"),
                value: latestMacAppDetailsRelease?.version ?? L10n.t("state.checking"),
                path: nil,
                icon: "tag",
                note: macRelatedReleaseNote
            )

            if let release = latestMacAppDetailsRelease {
                Button {
                    if let openReleaseDetails {
                        openReleaseDetails(release)
                    } else {
                        store.open(release.url)
                    }
                } label: {
                    Label(L10n.t("version.viewMacRelatedRelease"), systemImage: "doc.text.magnifyingglass")
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }

            if shouldShowMacAppUpdateActions {
                HStack(spacing: 8) {
                    Button {
                        openMacAppUpdate()
                    } label: {
                        Label(L10n.t("version.updateMacApp"), systemImage: "arrow.down.circle")
                    }

                    Button {
                        openCodexApp()
                    } label: {
                        Label(L10n.t("version.openCodex"), systemImage: "arrow.up.forward.app")
                    }
                }
                .buttonStyle(.borderless)
                .font(.caption)
            }

            VersionLine(
                title: L10n.t("version.cliHelper"),
                value: store.currentInstallation?.cliDisplayVersion ?? L10n.t("state.checking"),
                path: store.currentInstallation?.cliPath,
                icon: "terminal",
                note: cliNote,
                noteTone: cliNoteTone
            )

            if shouldShowCLIUpdateActions {
                HStack(spacing: 8) {
                    Button {
                        copyCLIUpdateCommand()
                    } label: {
                            Label(copiedUpdateCommand ? L10n.t("button.copied") : L10n.t("version.copyUpdateCommand"), systemImage: copiedUpdateCommand ? "checkmark" : "doc.on.doc")
                    }

                    if let releaseURL = (store.latestCLIRelease ?? store.latestGitHubRelease)?.url {
                        Button {
                            store.open(releaseURL)
                        } label: {
                            Label(L10n.t("version.openLatestRelease"), systemImage: "arrow.up.right.square")
                        }
                    }
                }
                .buttonStyle(.borderless)
                .font(.caption)

                if let command = store.currentInstallation?.cliUpdateCommand {
                    Text(command)
                        .font(.caption2.monospaced())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
            }

            if let checkedAt = store.currentInstallation?.checkedAt {
                Text(L10n.t("version.checkedAt", ReleaseFormatters.dateTime.string(from: checkedAt)))
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(compact ? 8 : 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
    }

    private var macAppSimpleStatus: (title: String, detail: String, tone: VersionNoteTone) {
        guard let snapshot = store.currentInstallation else {
            return (L10n.t("version.simple.checking"), L10n.t("version.macChecking"), .secondary)
        }

        if snapshot.appUpdateCheckFailed {
            return (L10n.t("version.simple.needsCheck"), L10n.t("version.macCheckFailed"), .warning)
        }

        switch snapshot.appUpdateState {
        case .updateAvailable:
            return (
                L10n.t("version.simple.updateAvailable"),
                L10n.t("version.simple.latestVersion", snapshot.appLatestDisplayVersion),
                .warning
            )
        case .upToDate:
            return (
                L10n.t("version.simple.current"),
                L10n.t("version.simple.currentVersion", snapshot.appDisplayVersion),
                .success
            )
        case .newerThanFeed:
            return (
                L10n.t("version.simple.current"),
                L10n.t("version.simple.currentVersion", snapshot.appDisplayVersion),
                .success
            )
        case .unknown:
            return (L10n.t("version.simple.needsCheck"), L10n.t("version.macUnknown"), .secondary)
        }
    }

    private var cliSimpleStatus: (title: String, detail: String, tone: VersionNoteTone) {
        guard let snapshot = store.currentInstallation else {
            return (L10n.t("version.simple.checking"), L10n.t("version.cliChecking"), .secondary)
        }
        guard let currentVersion = snapshot.cliVersion else {
            return (L10n.t("version.simple.needsCheck"), L10n.t("version.cliChecking"), .secondary)
        }
        guard let latestRelease = store.latestCLIRelease ?? store.latestGitHubRelease else {
            return (L10n.t("version.simple.checking"), L10n.t("version.cliWaitingForGitHub"), .secondary)
        }
        guard let latestVersion = CodexVersionParser.semanticVersion(from: latestRelease.version) else {
            return (
                L10n.t("version.simple.needsCheck"),
                L10n.t("version.cliCannotParseLatest", latestRelease.version),
                .secondary
            )
        }

        switch CodexVersionParser.compareSemanticVersions(currentVersion, latestRelease.version) {
        case .orderedAscending:
            return (
                L10n.t("version.simple.updateAvailable"),
                L10n.t("version.simple.latestVersion", latestVersion),
                .warning
            )
        case .orderedSame:
            return (
                L10n.t("version.simple.current"),
                L10n.t("version.simple.currentVersion", snapshot.cliDisplayVersion),
                .success
            )
        case .orderedDescending:
            return (
                L10n.t("version.simple.current"),
                L10n.t("version.simple.currentVersion", snapshot.cliDisplayVersion),
                .success
            )
        case nil:
            return (L10n.t("version.simple.needsCheck"), L10n.t("version.cliCannotCompare"), .secondary)
        @unknown default:
            return (L10n.t("version.simple.needsCheck"), L10n.t("state.unavailable"), .secondary)
        }
    }

    private var latestMacAppDetailsRelease: ReleaseItem? {
        store.latestMacAppUpdateDetailsRelease
    }

    private var macAppNote: String? {
        guard let snapshot = store.currentInstallation else {
            return L10n.t("version.macChecking")
        }

        if snapshot.appUpdateCheckFailed {
            return L10n.t("version.macCheckFailed")
        }

        switch snapshot.appUpdateState {
        case .updateAvailable:
            return L10n.t("version.macUpdateAvailable", snapshot.appLatestDisplayVersion)
        case .upToDate:
            return L10n.t("version.macUpToDate", snapshot.appLatestDisplayVersion)
        case .newerThanFeed:
            return L10n.t("version.macNewerThanFeed")
        case .unknown:
            return L10n.t("version.macUnknown")
        }
    }

    private var macRelatedReleaseNote: String? {
        guard let release = latestMacAppDetailsRelease else {
            return L10n.t("version.macRelatedWaiting")
        }

        return L10n.t("version.macRelatedNote", ReleaseFormatters.date.string(from: release.publishedAt))
    }

    private var macAppNoteTone: VersionNoteTone {
        guard let snapshot = store.currentInstallation else {
            return .secondary
        }

        switch snapshot.appUpdateState {
        case .updateAvailable:
            return .warning
        case .upToDate:
            return .success
        case .newerThanFeed, .unknown:
            return .secondary
        }
    }

    private var shouldShowMacAppUpdateActions: Bool {
        store.currentInstallation?.isMacAppUpdateAvailable == true
    }

    private var cliNote: String? {
        guard let currentVersion = store.currentInstallation?.cliVersion else {
            return L10n.t("version.cliChecking")
        }
        guard let latestRelease = store.latestCLIRelease ?? store.latestGitHubRelease else {
            return L10n.t("version.cliWaitingForGitHub")
        }
        guard let latestVersion = CodexVersionParser.semanticVersion(from: latestRelease.version) else {
            return L10n.t("version.cliCannotParseLatest", latestRelease.version)
        }

        switch CodexVersionParser.compareSemanticVersions(currentVersion, latestRelease.version) {
        case .orderedAscending:
            let installMethod = store.currentInstallation?.cliInstallMethod ?? L10n.t("version.installMethodUnknown")
            return L10n.t("version.cliOutdated", latestVersion, installMethod)
        case .orderedSame:
            return L10n.t("version.cliUpToDate", latestVersion)
        case .orderedDescending:
            return L10n.t("version.cliNewerThanGitHub", latestVersion)
        case nil:
            return L10n.t("version.cliCannotCompare")
        @unknown default:
            return nil
        }
    }

    private var shouldShowCLIUpdateActions: Bool {
        guard
            let currentVersion = store.currentInstallation?.cliVersion,
            let latestRelease = store.latestCLIRelease ?? store.latestGitHubRelease,
            CodexVersionParser.compareSemanticVersions(currentVersion, latestRelease.version) == .orderedAscending,
            store.currentInstallation?.cliUpdateCommand != nil
        else {
            return false
        }

        return true
    }

    private var cliNoteTone: VersionNoteTone {
        guard
            let currentVersion = store.currentInstallation?.cliVersion,
            let latestRelease = store.latestCLIRelease ?? store.latestGitHubRelease,
            let comparison = CodexVersionParser.compareSemanticVersions(currentVersion, latestRelease.version)
        else {
            return .secondary
        }

        switch comparison {
        case .orderedAscending:
            return .warning
        case .orderedSame:
            return .success
        case .orderedDescending:
            return .secondary
        }
    }

    private func openMacAppUpdate() {
        let url = store.currentInstallation?.appUpdateDownloadURL ?? AppConstants.codexMacDownloadURL
        store.open(url)
    }

    private func openLatestMacAppDetails() {
        guard let release = latestMacAppDetailsRelease else {
            return
        }

        if let openReleaseDetails {
            openReleaseDetails(release)
        } else {
            store.open(release.url)
        }
    }

    private func openCodexApp() {
        guard let appPath = store.currentInstallation?.appPath else {
            return
        }

        store.open(URL(fileURLWithPath: appPath))
    }

    private func copyCLIUpdateCommand() {
        guard let command = store.currentInstallation?.cliUpdateCommand else {
            return
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(command, forType: .string)
        copiedUpdateCommand = true

        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            await MainActor.run {
                copiedUpdateCommand = false
            }
        }
    }
}

private enum VersionNoteTone {
    case secondary
    case success
    case warning
}

private struct VersionStatusRow: View {
    let icon: String
    let title: String
    let status: String
    let detail: String
    let tone: VersionNoteTone
    var actionHint: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        if let action {
            Button(action: action) {
                rowContent
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle())
            .help(actionHint ?? title)
        } else {
            rowContent
        }
    }

    private var rowContent: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 18)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title)
                        .font(.callout.weight(.semibold))

                    Text(status)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(statusColor)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(statusColor.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                }

                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                if let actionHint {
                    Label(actionHint, systemImage: "doc.text.magnifyingglass")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.blue)
                }
            }

            Spacer(minLength: 0)

            if action != nil {
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
    }

    private var statusColor: Color {
        switch tone {
        case .secondary:
            .secondary
        case .success:
            .green
        case .warning:
            .orange
        }
    }
}

private struct VersionLine: View {
    let title: String
    let value: String
    let path: String?
    let icon: String
    var note: String?
    var noteTone: VersionNoteTone = .secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.secondary)
                .frame(width: 16)

            Text(title)
                .foregroundStyle(.secondary)
                .frame(width: 68, alignment: .leading)

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .fontWeight(.medium)
                    .lineLimit(1)

                if let path, !path.isEmpty {
                    Text(path)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                if let note, !note.isEmpty {
                    Text(note)
                        .font(.caption2)
                        .foregroundStyle(noteColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Spacer(minLength: 0)
        }
        .font(.caption)
    }

    private var noteColor: Color {
        switch noteTone {
        case .secondary:
            .secondary
        case .success:
            .green
        case .warning:
            .orange
        }
    }
}

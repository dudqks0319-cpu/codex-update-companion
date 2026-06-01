import AppKit
import SwiftUI

struct CurrentVersionView: View {
    @ObservedObject var store: ReleaseStore
    var compact = false
    @State private var copiedUpdateCommand = false

    var body: some View {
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
                value: store.latestMacAppRelatedRelease?.version ?? L10n.t("state.checking"),
                path: nil,
                icon: "tag",
                note: macRelatedReleaseNote
            )

            if let release = store.latestMacAppRelatedRelease {
                Button {
                    store.open(release.url)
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
        guard let release = store.latestMacAppRelatedRelease else {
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

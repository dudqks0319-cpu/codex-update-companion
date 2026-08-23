import AppKit
import SwiftUI

struct PopoverView: View {
    @ObservedObject var store: ReleaseStore
    let openSettings: () -> Void
    let openDetails: (ReleaseItem) -> Void
    @State private var selectedFeed: ReleaseFeedScope = .macApp
    private static let feedTopID = "release-feed-top"

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()

            if let errorMessage = store.errorMessage, store.releases.isEmpty {
                ErrorStateView(message: errorMessage) {
                    Task { await store.refresh(sendNotifications: false) }
                }
            } else {
                content
            }

            Divider()
            footer
        }
        .frame(width: 500, height: 680)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: store.isCodexRunning ? "bolt.circle.fill" : "bolt.circle")
                    .foregroundStyle(store.isCodexRunning ? .green : .secondary)
                    .font(.title3)

                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.t("popover.simpleTitle"))
                        .font(.headline)
                    Text(L10n.t("popover.simpleSubtitle"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Button {
                    Task { await store.refresh(sendNotifications: false) }
                } label: {
                    Image(systemName: store.isLoading ? "arrow.triangle.2.circlepath" : "arrow.clockwise")
                }
                .buttonStyle(.borderless)
                .help(L10n.t("button.refresh"))
                .disabled(store.isLoading)

                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                }
                .buttonStyle(.borderless)
                .help(L10n.t("button.settings"))
            }

            HStack(spacing: 8) {
                Button {
                    store.open(store.changelogURL)
                } label: {
                    Label(L10n.t("popover.officialChangelog"), systemImage: "safari")
                }
                .buttonStyle(.link)

                Spacer()

                if store.unreadCount > 0 {
                    Button(L10n.t("button.markAllRead")) {
                        store.markAllRead()
                    }
                    .buttonStyle(.borderless)
                }
            }
            .font(.caption)

            CurrentVersionView(
                store: store,
                compact: true,
                openReleaseDetails: openDetails
            )

            if let errorMessage = store.errorMessage {
                HStack(alignment: .top, spacing: 8) {
                    Image(systemName: "wifi.exclamationmark")
                    Text(errorMessage)
                        .lineLimit(2)
                    Spacer()
                }
                .font(.caption)
                .foregroundStyle(.orange)
                .padding(8)
                .background(.orange.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
            }
        }
        .padding(14)
    }

    private var content: some View {
        VStack(spacing: 0) {
            ReleaseFeedSelector(
                selectedFeed: $selectedFeed,
                store: store
            )
            .padding(.horizontal, 12)
            .padding(.top, 10)
            .padding(.bottom, 8)

            let sections = store.visibleReleaseSections(for: selectedFeed)
            let showMacUpdateHistory = selectedFeed == .macApp &&
                store.currentInstallation?.recentMacAppUpdates.isEmpty == false
            let showMacUpdateCard = selectedFeed == .macApp &&
                store.currentInstallation?.isMacAppUpdateAvailable == true
            if sections.isEmpty && !showMacUpdateHistory && !showMacUpdateCard {
                ReleaseFeedEmptyStateView(feed: selectedFeed) {
                    Task { await store.refresh(sendNotifications: false) }
                }
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        Color.clear
                            .frame(height: 0)
                            .id(Self.feedTopID)

                        LazyVStack(alignment: .leading, spacing: 16) {
                            if showMacUpdateHistory || showMacUpdateCard {
                                MacAppUpdateHistoryCard(store: store)
                            }

                            ForEach(sections) { section in
                                ReleaseListSectionView(
                                    section: section,
                                    store: store,
                                    openDetails: openDetails
                                )
                            }
                        }
                        .padding(12)
                    }
                    .onAppear {
                        proxy.scrollTo(Self.feedTopID, anchor: .top)
                    }
                    .onChange(of: selectedFeed) { _, _ in
                        proxy.scrollTo(Self.feedTopID, anchor: .top)
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing: 8) {
            Text(L10n.t("popover.unofficialNotice"))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Spacer()
            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
            }
            .buttonStyle(.borderless)
            .help(L10n.t("button.quit"))
        }
        .font(.caption2)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

private struct MacAppUpdateHistoryCard: View {
    @ObservedObject var store: ReleaseStore

    var body: some View {
        if let snapshot = store.currentInstallation {
            let updates = updateHistory(for: snapshot)
            let isUpdateAvailable = snapshot.isMacAppUpdateAvailable
            let tone = isUpdateAvailable ? Color.orange : Color.green
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: isUpdateAvailable ? "arrow.down.circle.fill" : "clock.arrow.circlepath")
                        .font(.title3)
                        .foregroundStyle(tone)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(isUpdateAvailable ? L10n.t("updates.macAvailable.title") : L10n.t("updates.macHistory.title"))
                                .font(.headline)

                            Text(isUpdateAvailable ? L10n.t("version.simple.updateAvailable") : L10n.t("version.simple.current"))
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(tone)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(tone.opacity(0.14), in: RoundedRectangle(cornerRadius: 6))
                        }

                        if isUpdateAvailable {
                            Text(
                                L10n.t(
                                    "updates.macAvailable.detail",
                                    snapshot.appDisplayVersion,
                                    snapshot.appLatestDisplayVersion
                                )
                            )
                            .font(.callout)
                            .foregroundStyle(.primary)
                        } else {
                            Text(
                                L10n.t(
                                    "updates.macHistory.detail",
                                    snapshot.appDisplayVersion,
                                    updates.count
                                )
                            )
                            .font(.callout)
                            .foregroundStyle(.primary)
                        }

                        Text(isUpdateAvailable ? L10n.t("updates.macAvailable.note") : L10n.t("updates.macHistory.note"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)
                }

                if !updates.isEmpty {
                    MacAppUpdateHistoryView(
                        updates: updates,
                        relatedReleaseForUpdate: { store.macAppDetailsRelease(for: $0) },
                        openURL: store.open
                    )
                }

                HStack(spacing: 10) {
                    if isUpdateAvailable {
                        Button {
                            let url = snapshot.appUpdateDownloadURL ?? AppConstants.codexMacDownloadURL
                            store.open(url)
                        } label: {
                            Label(L10n.t("version.updateMacApp"), systemImage: "arrow.down.circle")
                        }
                    }

                    if let appPath = snapshot.appPath {
                        Button {
                            store.open(URL(fileURLWithPath: appPath))
                        } label: {
                            Label(L10n.t("version.openCodex"), systemImage: "arrow.up.forward.app")
                        }
                    }

                    Spacer()
                }
                .font(.caption)
                .buttonStyle(.borderless)
            }
            .padding(14)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(tone.opacity(0.35), lineWidth: 1)
            )
            .accessibilityElement(children: .contain)
        }
    }

    private func updateHistory(for snapshot: CodexInstallationSnapshot) -> [CodexMacAppUpdate] {
        let pendingUpdates = snapshot.pendingMacAppUpdates
        if !pendingUpdates.isEmpty {
            return pendingUpdates
        }

        let recentUpdates = snapshot.recentMacAppUpdates
        if !recentUpdates.isEmpty {
            return recentUpdates
        }

        guard let latestVersion = snapshot.appLatestVersion, let latestBuild = snapshot.appLatestBuild else {
            return []
        }

        return [
            CodexMacAppUpdate(
                version: latestVersion,
                build: latestBuild,
                title: L10n.t("updates.macAvailable.itemFallback"),
                publishedAt: snapshot.appUpdatePublishedAt,
                downloadURL: snapshot.appUpdateDownloadURL,
                appcastURL: snapshot.appUpdateFeedURL ?? AppConstants.codexMacAppcastURL
            )
        ]
    }
}

private struct MacAppUpdateHistoryView: View {
    let updates: [CodexMacAppUpdate]
    let relatedReleaseForUpdate: (CodexMacAppUpdate) -> ReleaseItem?
    let openURL: (URL) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(releaseNoteGroups) { group in
                MacAppReleaseNoteSummaryView(
                    group: group,
                    openURL: openURL
                )
            }

            HStack(spacing: 6) {
                Image(systemName: "calendar")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 16)
                    .accessibilityHidden(true)

                Text(L10n.t("updates.macAvailable.historyTitle"))
                    .font(.subheadline.weight(.semibold))

                Text(L10n.t("detail.count", updates.count))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.12), in: Capsule())

                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(updates.prefix(12).enumerated()), id: \.offset) { _, update in
                    MacAppUpdateHistoryRow(
                        update: update,
                        relatedRelease: relatedReleaseForUpdate(update),
                        openURL: openURL
                    )
                }
            }
        }
        .padding(.vertical, 2)
    }

    private var releaseNoteGroups: [MacAppReleaseNoteGroup] {
        var groups: [MacAppReleaseNoteGroup] = []
        var seenReleaseIDs = Set<String>()

        for update in updates {
            guard let release = relatedReleaseForUpdate(update), !seenReleaseIDs.contains(release.id) else {
                continue
            }

            let matchingUpdates = updates.filter { otherUpdate in
                relatedReleaseForUpdate(otherUpdate)?.id == release.id
            }

            groups.append(
                MacAppReleaseNoteGroup(
                    id: release.id,
                    release: release,
                    updates: matchingUpdates
                )
            )
            seenReleaseIDs.insert(release.id)
        }

        return groups
    }
}

private struct MacAppReleaseNoteGroup: Identifiable {
    let id: String
    let release: ReleaseItem
    let updates: [CodexMacAppUpdate]
}

private struct MacAppReleaseNoteSummaryView: View {
    let group: MacAppReleaseNoteGroup
    let openURL: (URL) -> Void

    private var digest: FriendlyReleaseDigest {
        FriendlyReleaseDigestBuilder.digest(for: group.release)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "doc.text.magnifyingglass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.blue)
                    .frame(width: 24, height: 24)
                    .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 3) {
                    Text(group.release.title)
                        .font(.subheadline.weight(.semibold))
                    Text(releaseMetaText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }

            VStack(alignment: .leading, spacing: 12) {
                ForEach(digest.sections.prefix(3)) { section in
                    MacAppReleaseNoteSectionView(section: section)
                }
            }

            Button {
                openURL(group.release.url)
            } label: {
                Label(L10n.t("updates.macAvailable.releaseNotes"), systemImage: "arrow.up.right.square")
            }
            .font(.caption)
            .buttonStyle(.borderless)
        }
        .padding(12)
        .background(.quaternary.opacity(0.30), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .contain)
    }

    private var releaseMetaText: String {
        let date = ReleaseFormatters.date.string(from: group.release.publishedAt)
        let buildCount = L10n.t("detail.count", group.updates.count)
        return "\(date) · \(L10n.t("updates.macHistory.officialNote")) · \(buildCount)"
    }
}

private struct MacAppReleaseNoteSectionView: View {
    let section: FriendlyChangeSection

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Image(systemName: section.systemImage)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(section.tint)
                    .frame(width: 18)
                    .accessibilityHidden(true)

                Text(section.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(L10n.t("detail.count", section.changes.count))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.12), in: Capsule())
            }

            VStack(alignment: .leading, spacing: 9) {
                ForEach(section.changes.prefix(5)) { change in
                    MacAppReleaseNoteChangeView(change: change)
                }
            }
        }
    }
}

private struct MacAppReleaseNoteChangeView: View {
    let change: FriendlyChange

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(change.userBenefitTitle)
                .font(.callout.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)

            VStack(alignment: .leading, spacing: 3) {
                ForEach(bulletTexts, id: \.self) { text in
                    HStack(alignment: .top, spacing: 6) {
                        Circle()
                            .fill(.secondary.opacity(0.65))
                            .frame(width: 4, height: 4)
                            .padding(.top, 7)
                            .accessibilityHidden(true)

                        Text(text)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineSpacing(1)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
    }

    private var bulletTexts: [String] {
        var texts: [String] = []
        appendUnique(change.plainDetail, to: &texts)
        appendUnique(change.whyItMatters, to: &texts)
        return Array(texts.prefix(2))
    }

    private func appendUnique(_ text: String, to texts: inout [String]) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !texts.contains(trimmed) else {
            return
        }
        texts.append(trimmed)
    }
}

private struct MacAppUpdateHistoryRow: View {
    let update: CodexMacAppUpdate
    let relatedRelease: ReleaseItem?
    let openURL: (URL) -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(Color.orange.opacity(0.75))
                .frame(width: 7, height: 7)
                .padding(.top, 6)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(dateText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(update.displayVersion)
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)

                    Spacer(minLength: 0)
                }

                Text(titleText)
                    .font(.callout.weight(.semibold))
                    .lineLimit(2)

                if let summary = summaryText {
                    Text(summary)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if let releaseNotesURL {
                    Button {
                        openURL(releaseNotesURL)
                    } label: {
                        Label(L10n.t("updates.macAvailable.releaseNotes"), systemImage: "doc.text")
                    }
                    .font(.caption)
                    .buttonStyle(.borderless)
                    .padding(.top, 1)
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(dateText), \(titleText), \(update.displayVersion)")
    }

    private var dateText: String {
        guard let publishedAt = update.publishedAt else {
            return L10n.t("updates.macAvailable.noDate")
        }

        return ReleaseFormatters.date.string(from: publishedAt)
    }

    private var summaryText: String? {
        if let summary = update.summary?.trimmingCharacters(in: .whitespacesAndNewlines), !summary.isEmpty {
            return summary
        }

        if let relatedRelease, matchesRelatedRelease(relatedRelease) {
            return relatedRelease.koreanSummary
        }

        return L10n.t("updates.macHistory.distributionOnly")
    }

    private var releaseNotesURL: URL? {
        if let releaseNotesURL = update.releaseNotesURL {
            return releaseNotesURL
        }

        if let relatedRelease, matchesRelatedRelease(relatedRelease) {
            return relatedRelease.url
        }

        return nil
    }

    private var titleText: String {
        guard let title = update.title?.trimmingCharacters(in: .whitespacesAndNewlines),
              !title.isEmpty,
              title != update.version
        else {
            return L10n.t("updates.macAvailable.itemFallback")
        }

        return title
    }

    private func matchesRelatedRelease(_ release: ReleaseItem) -> Bool {
        let family = update.version
            .split(separator: ".")
            .prefix(2)
            .joined(separator: ".")
        guard !family.isEmpty else {
            return false
        }

        return release.title.contains(family) || release.rawBody.contains(family)
    }
}

private extension FriendlyChangeSection {
    var systemImage: String {
        let lower = rawTitle.lowercased()
        if lower.contains("새 기능") || lower.contains("new feature") {
            return "sparkles"
        }
        if lower.contains("수정된 문제") {
            return "checkmark.seal"
        }
        if lower.contains("개선") || lower.contains("bug") || lower.contains("fix") {
            return "wrench.and.screwdriver"
        }
        return "list.bullet.rectangle"
    }

    var tint: Color {
        let lower = rawTitle.lowercased()
        if lower.contains("새 기능") || lower.contains("new feature") {
            return .blue
        }
        if lower.contains("수정된 문제") {
            return .green
        }
        if lower.contains("개선") || lower.contains("bug") || lower.contains("fix") {
            return .orange
        }
        return .secondary
    }
}

private struct ReleaseFeedSelector: View {
    @Binding var selectedFeed: ReleaseFeedScope
    @ObservedObject var store: ReleaseStore

    var body: some View {
        HStack(spacing: 8) {
            ForEach(ReleaseFeedScope.allCases) { feed in
                Button {
                    selectedFeed = feed
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: feed.systemImage)
                            .font(.caption.weight(.semibold))
                            .accessibilityHidden(true)

                        Text(feed.title)

                        Text(L10n.t("detail.count", store.visibleReleaseCount(for: feed)))
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .frame(maxWidth: .infinity)
                    .background(
                        selectedFeed == feed ? Color.accentColor.opacity(0.16) : Color.secondary.opacity(0.10),
                        in: RoundedRectangle(cornerRadius: 7)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 7)
                            .stroke(
                                selectedFeed == feed ? Color.accentColor.opacity(0.45) : Color.secondary.opacity(0.18),
                                lineWidth: 1
                            )
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(feed.title), \(L10n.t("detail.count", store.visibleReleaseCount(for: feed)))")
                .accessibilityAddTraits(selectedFeed == feed ? .isSelected : [])
            }
        }
    }
}

private struct ReleaseListSectionView: View {
    let section: ReleaseDisplaySection
    @ObservedObject var store: ReleaseStore
    let openDetails: (ReleaseItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: section.systemImage)
                    .font(.system(size: 12, weight: .semibold))
                    .frame(width: 16)
                    .foregroundStyle(.secondary)

                Text(section.title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                Text(L10n.t("detail.count", section.releases.count))
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.secondary.opacity(0.12), in: Capsule())

                Spacer()
            }
            .padding(.horizontal, 2)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(section.title), \(L10n.t("detail.count", section.releases.count))")

            LazyVStack(alignment: .leading, spacing: 10) {
                ForEach(section.releases) { release in
                    ReleaseCardView(
                        store: store,
                        item: release,
                        openDetails: { openDetails(release) }
                    )
                }
            }
        }
    }
}

private struct ReleaseFeedEmptyStateView: View {
    let feed: ReleaseFeedScope
    let refresh: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: feed.systemImage)
                .font(.system(size: 34))
                .foregroundStyle(.secondary)
            Text(feed.emptyTitle)
                .font(.headline)
            Text(feed.emptyMessage)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            Button(L10n.t("button.refresh"), action: refresh)
            Spacer()
        }
        .padding()
    }
}

private struct ErrorStateView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "wifi.slash")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(L10n.t("state.loadFailed.title"))
                .font(.headline)
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 300)
            Button(L10n.t("button.retry"), action: retry)
            Spacer()
        }
        .padding()
    }
}

private struct EmptyStateView: View {
    let refresh: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "tray")
                .font(.system(size: 36))
                .foregroundStyle(.secondary)
            Text(L10n.t("state.empty.title"))
                .font(.headline)
            Text(L10n.t("state.empty.message"))
                .font(.caption)
                .foregroundStyle(.secondary)
            Button(L10n.t("button.refresh"), action: refresh)
            Spacer()
        }
        .padding()
    }
}

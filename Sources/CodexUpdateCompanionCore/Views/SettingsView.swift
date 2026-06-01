import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: ReleaseStore

    private let columns = [
        GridItem(.flexible(), spacing: 8),
        GridItem(.flexible(), spacing: 8)
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                title
                versionSection
                behaviorSection
                interestSection
                dataSection
                noticeSection
            }
            .padding(22)
        }
        .frame(minWidth: 500, minHeight: 560)
    }

    private var title: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Codex Update Companion")
                .font(.title2.weight(.semibold))
            Text(L10n.t("settings.subtitle"))
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var versionSection: some View {
        SettingsSection(title: L10n.t("settings.section.currentVersions")) {
            CurrentVersionView(store: store)

            Text(L10n.t("settings.versionHelp"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var behaviorSection: some View {
        SettingsSection(title: L10n.t("settings.section.behavior")) {
            Toggle(
                L10n.t("settings.toggle.notifications"),
                isOn: Binding(
                    get: { store.notificationsEnabled },
                    set: { store.setNotificationsEnabled($0) }
                )
            )

            Toggle(
                L10n.t("settings.toggle.launchAtLogin"),
                isOn: Binding(
                    get: { store.launchAtLoginEnabled },
                    set: { store.setLaunchAtLoginEnabled($0) }
                )
            )

            Toggle(
                L10n.t("settings.toggle.onlyShowWhenCodexRuns"),
                isOn: Binding(
                    get: { store.onlyShowWhenCodexRuns },
                    set: { store.setOnlyShowWhenCodexRuns($0) }
                )
            )

            Text(L10n.t("settings.onlyShowHelp"))
                .font(.caption)
                .foregroundStyle(.secondary)

            if let message = store.settingsErrorMessage {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }

    private var interestSection: some View {
        SettingsSection(title: L10n.t("settings.section.interests")) {
            HStack {
                Button(L10n.t("button.selectAll")) {
                    Category.allCases.forEach { store.toggleCategory($0, enabled: true) }
                }
                Button(L10n.t("button.clearAll")) {
                    Category.allCases.forEach { store.toggleCategory($0, enabled: false) }
                }
                Spacer()
            }
            .buttonStyle(.borderless)
            .font(.caption)

            LazyVGrid(columns: columns, alignment: .leading, spacing: 8) {
                ForEach(Category.allCases) { category in
                    Toggle(
                        isOn: Binding(
                            get: { store.enabledCategories.contains(category) },
                            set: { store.toggleCategory(category, enabled: $0) }
                        )
                    ) {
                        Label(category.displayName, systemImage: category.systemImage)
                    }
                    .toggleStyle(.checkbox)
                }
            }
        }
    }

    private var dataSection: some View {
        SettingsSection(title: L10n.t("settings.section.data")) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.t("settings.cachedReleases", store.releases.count))
                    if let lastRefreshAt = store.lastRefreshAt {
                        Text(L10n.t("settings.lastRefresh", ReleaseFormatters.dateTime.string(from: lastRefreshAt)))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                Button {
                    Task { await store.refresh(sendNotifications: false) }
                } label: {
                    Label(L10n.t("button.refresh"), systemImage: "arrow.clockwise")
                }
                .disabled(store.isLoading)

                Button(role: .destructive) {
                    store.clearCache()
                } label: {
                    Label(L10n.t("button.clearCache"), systemImage: "trash")
                }
            }

            HStack {
                Button {
                    store.open(store.githubReleasesWebURL)
                } label: {
                    Label("GitHub releases", systemImage: "arrow.up.right.square")
                }

                Button {
                    store.open(store.changelogURL)
                } label: {
                    Label("OpenAI changelog", systemImage: "safari")
                }
            }
            .buttonStyle(.borderless)
        }
    }

    private var noticeSection: some View {
        SettingsSection(title: L10n.t("settings.section.securityPrivacy")) {
            Text(L10n.t("settings.securityPrivacyText"))
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text(L10n.t("settings.supportedLanguages"))
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Text("Unofficial companion app. Not affiliated with OpenAI.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

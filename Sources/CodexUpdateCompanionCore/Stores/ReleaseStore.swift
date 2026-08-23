import AppKit
import Combine
import Foundation

struct ReleaseDisplaySection: Identifiable, Equatable {
    let id: String
    let title: String
    let systemImage: String
    let releases: [ReleaseItem]
}

enum ReleaseFeedScope: String, CaseIterable, Identifiable {
    case macApp = "mac_app"
    case cli
    case githubReleases = "github_releases"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .macApp:
            L10n.t("updates.filter.macApp")
        case .cli:
            L10n.t("updates.filter.cli")
        case .githubReleases:
            L10n.t("updates.filter.github")
        }
    }

    var sectionTitle: String {
        switch self {
        case .macApp:
            L10n.t("updates.section.macApp")
        case .cli:
            L10n.t("updates.section.cli")
        case .githubReleases:
            L10n.t("updates.section.github")
        }
    }

    var systemImage: String {
        switch self {
        case .macApp:
            "macwindow"
        case .cli:
            "terminal"
        case .githubReleases:
            "tag"
        }
    }

    var emptyTitle: String {
        switch self {
        case .macApp:
            L10n.t("updates.empty.macApp.title")
        case .cli:
            L10n.t("updates.empty.cli.title")
        case .githubReleases:
            L10n.t("updates.empty.github.title")
        }
    }

    var emptyMessage: String {
        switch self {
        case .macApp:
            L10n.t("updates.empty.macApp.message")
        case .cli:
            L10n.t("updates.empty.cli.message")
        case .githubReleases:
            L10n.t("updates.empty.github.message")
        }
    }
}

@MainActor
public final class ReleaseStore: ObservableObject {
    @Published var releases: [ReleaseItem]
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isCodexRunning = false
    @Published var lastRefreshAt: Date?
    @Published var notificationsEnabled: Bool
    @Published var launchAtLoginEnabled: Bool
    @Published var onlyShowWhenCodexRuns: Bool
    @Published var enabledCategories: Set<Category>
    @Published var settingsErrorMessage: String?
    @Published var currentInstallation: CodexInstallationSnapshot?
    @Published var isCheckingVersions = false

    var unreadCount: Int {
        releases.filter { !$0.isRead }.count
    }

    var visibleReleases: [ReleaseItem] {
        let selected = enabledCategories
        guard !selected.isEmpty else {
            return releases
        }
        return releases.filter { item in
            !selected.isDisjoint(with: item.categories)
        }
    }

    var visibleReleaseSections: [ReleaseDisplaySection] {
        visibleReleaseSections(for: .macApp)
    }

    func visibleReleaseSections(for scope: ReleaseFeedScope) -> [ReleaseDisplaySection] {
        let scopedReleases = visibleReleases.filter { release in
            Self.includes(release, in: scope)
        }
        guard !scopedReleases.isEmpty else {
            return []
        }

        return [
            ReleaseDisplaySection(
                id: scope.id,
                title: scope.sectionTitle,
                systemImage: scope.systemImage,
                releases: scopedReleases
            )
        ]
    }

    func visibleReleaseCount(for scope: ReleaseFeedScope) -> Int {
        let releaseCount = visibleReleases.filter { release in
            Self.includes(release, in: scope)
        }.count

        if scope == .macApp {
            if let historyCount = currentInstallation?.recentMacAppUpdates.count, historyCount > 0 {
                return releaseCount + historyCount
            }

            if currentInstallation?.isMacAppUpdateAvailable == true {
                return releaseCount + 1
            }
        }

        return releaseCount
    }

    func macAppDetailsRelease(for update: CodexMacAppUpdate) -> ReleaseItem? {
        let family = Self.macVersionFamily(for: update.version)
        let matchingOfficialRelease = releases
            .filter { release in
                release.source == .openAIChangelog &&
                    release.categories.contains(.codexApp) &&
                    Self.macRelease(release, matchesVersionFamily: family)
            }
            .max { $0.publishedAt < $1.publishedAt }

        return matchingOfficialRelease ?? BuiltInReleaseNotes.macAppReleaseNote(for: update.version)
    }

    var changelogURL: URL {
        AppConstants.codexChangelogURL
    }

    var githubReleasesWebURL: URL {
        AppConstants.githubReleasesWebURL
    }

    var latestGitHubRelease: ReleaseItem? {
        releases
            .filter { $0.source == .githubRelease }
            .max { $0.publishedAt < $1.publishedAt }
    }

    var latestCLIRelease: ReleaseItem? {
        releases
            .filter { $0.categories.contains(.codexCLI) }
            .max { $0.publishedAt < $1.publishedAt }
    }

    var latestMacAppRelatedRelease: ReleaseItem? {
        releases
            .filter { $0.categories.contains(.codexApp) }
            .max { $0.publishedAt < $1.publishedAt }
    }

    var latestMacAppUpdateDetailsRelease: ReleaseItem? {
        if let update = currentInstallation?.recentMacAppUpdates.first,
           let release = macAppDetailsRelease(for: update) {
            return release
        }

        return releases
            .filter { $0.source == .openAIChangelog && $0.categories.contains(.codexApp) }
            .max { $0.publishedAt < $1.publishedAt }
    }

    private let cacheStore: ReleaseCacheStore
    private let githubService: any GitHubReleaseFetching
    private let changelogService: any OpenAIChangelogFetching
    private let processMonitor: CodexProcessMonitor
    private let notificationService: any NotificationSending
    private let loginItemService: LoginItemService
    private let versionService: any CodexVersionProviding
    private let builtInReleaseNotes: [ReleaseItem]
    private let defaults: UserDefaults

    public convenience init() {
        self.init(
            cacheStore: ReleaseCacheStore(),
            githubService: GitHubReleaseService(),
            changelogService: OpenAIChangelogService(),
            processMonitor: CodexProcessMonitor(),
            notificationService: NotificationService(),
            loginItemService: LoginItemService(),
            versionService: CodexVersionService(),
            builtInReleaseNotes: BuiltInReleaseNotes.items,
            defaults: .standard
        )
    }

    init(
        cacheStore: ReleaseCacheStore = ReleaseCacheStore(),
        githubService: any GitHubReleaseFetching = GitHubReleaseService(),
        changelogService: any OpenAIChangelogFetching = OpenAIChangelogService(),
        processMonitor: CodexProcessMonitor = CodexProcessMonitor(),
        notificationService: any NotificationSending = NotificationService(),
        loginItemService: LoginItemService = LoginItemService(),
        versionService: any CodexVersionProviding = CodexVersionService(),
        builtInReleaseNotes: [ReleaseItem] = [],
        defaults: UserDefaults = .standard
    ) {
        self.cacheStore = cacheStore
        self.githubService = githubService
        self.changelogService = changelogService
        self.processMonitor = processMonitor
        self.notificationService = notificationService
        self.loginItemService = loginItemService
        self.versionService = versionService
        self.builtInReleaseNotes = builtInReleaseNotes
        self.defaults = defaults

        releases = cacheStore.load()
        notificationsEnabled = defaults.object(forKey: DefaultsKey.notificationsEnabled) as? Bool ?? false
        onlyShowWhenCodexRuns = defaults.object(forKey: DefaultsKey.onlyShowWhenCodexRuns) as? Bool ?? false
        launchAtLoginEnabled = loginItemService.isEnabled
        enabledCategories = Self.loadEnabledCategories(from: defaults)
    }

    public func start() {
        processMonitor.onChange = { [weak self] running in
            Task { @MainActor in
                self?.handleCodexStateChange(running)
            }
        }
        processMonitor.start()

        Task {
            await refresh(sendNotifications: false)
        }
    }

    public func stop() {
        processMonitor.stop()
    }

    func refresh(sendNotifications: Bool = true) async {
        guard !isLoading else {
            return
        }

        isLoading = true
        errorMessage = nil
        await refreshCurrentVersions()

        let knownIDs = Set(releases.map(\.id))
        let hadExistingCache = !releases.isEmpty

        let githubResult = await fetchResult {
            try await githubService.fetchLatestReleases()
        }
        let changelogResult = await fetchResult {
            try await changelogService.fetchLatestEntries()
        }

        let fetched = builtInReleaseNotes + githubResult.items + changelogResult.items
        if fetched.isEmpty, let error = githubResult.error ?? changelogResult.error {
            errorMessage = errorMessage(for: error)
            isLoading = false
            return
        }

        do {
            let merged = merge(fetched: fetched, existing: releases)
            let newReleases = merged.filter { !knownIDs.contains($0.id) }

            releases = merged
            lastRefreshAt = Date()
            try cacheStore.save(merged)

            if sendNotifications, hadExistingCache {
                await notificationService.notifyNewReleases(newReleases, enabled: notificationsEnabled)
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }

        isLoading = false
    }

    private func fetchResult(_ work: () async throws -> [ReleaseItem]) async -> (items: [ReleaseItem], error: Error?) {
        do {
            return (try await work(), nil)
        } catch {
            return ([], error)
        }
    }

    private func errorMessage(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }

    func refreshCurrentVersions() async {
        guard !isCheckingVersions else {
            return
        }

        isCheckingVersions = true
        currentInstallation = await versionService.currentSnapshot()
        isCheckingVersions = false
    }

    func markRead(_ item: ReleaseItem) {
        updateRelease(id: item.id) { release in
            release.isRead = true
            release.updatedAt = Date()
        }
    }

    func markUnread(_ item: ReleaseItem) {
        updateRelease(id: item.id) { release in
            release.isRead = false
            release.updatedAt = Date()
        }
    }

    func markAllRead() {
        for index in releases.indices {
            releases[index].isRead = true
            releases[index].updatedAt = Date()
        }
        persistCache()
    }

    func clearCache() {
        do {
            try cacheStore.clear()
            releases = []
            errorMessage = nil
        } catch {
            errorMessage = L10n.t("error.clearCache", error.localizedDescription)
        }
    }

    func open(_ url: URL) {
        NSWorkspace.shared.open(url)
    }

    func setNotificationsEnabled(_ enabled: Bool) {
        notificationsEnabled = enabled
        defaults.set(enabled, forKey: DefaultsKey.notificationsEnabled)

        if enabled {
            Task {
                _ = await notificationService.requestAuthorization()
            }
        }
    }

    func setLaunchAtLoginEnabled(_ enabled: Bool) {
        do {
            try loginItemService.setEnabled(enabled)
            launchAtLoginEnabled = loginItemService.isEnabled
            settingsErrorMessage = nil
        } catch {
            launchAtLoginEnabled = loginItemService.isEnabled
            settingsErrorMessage = L10n.t("error.launchAtLogin", error.localizedDescription)
        }
    }

    func setOnlyShowWhenCodexRuns(_ enabled: Bool) {
        onlyShowWhenCodexRuns = enabled
        defaults.set(enabled, forKey: DefaultsKey.onlyShowWhenCodexRuns)
    }

    func toggleCategory(_ category: Category, enabled: Bool) {
        if enabled {
            enabledCategories.insert(category)
        } else {
            enabledCategories.remove(category)
        }

        let rawValues = enabledCategories.map(\.rawValue).sorted()
        defaults.set(rawValues, forKey: DefaultsKey.enabledCategories)
    }

    private func handleCodexStateChange(_ running: Bool) {
        let didLaunch = running && !isCodexRunning
        isCodexRunning = running

        if didLaunch {
            Task {
                await refresh()
            }
        }
    }

    private func updateRelease(id: String, mutate: (inout ReleaseItem) -> Void) {
        guard let index = releases.firstIndex(where: { $0.id == id }) else {
            return
        }

        mutate(&releases[index])
        persistCache()
    }

    private func persistCache() {
        do {
            try cacheStore.save(releases)
        } catch {
            errorMessage = L10n.t("error.saveCache", error.localizedDescription)
        }
    }

    private func merge(fetched: [ReleaseItem], existing: [ReleaseItem]) -> [ReleaseItem] {
        let existingByID = Dictionary(uniqueKeysWithValues: existing.map { ($0.id, $0) })
        let fetchedIDs = Set(fetched.map(\.id))

        var merged = fetched.map { release in
            var release = release
            if let cached = existingByID[release.id] {
                release.isRead = cached.isRead
                release.createdAt = cached.createdAt
            }
            release.updatedAt = Date()
            return release
        }

        merged.append(contentsOf: existing.filter { !fetchedIDs.contains($0.id) })

        return Array(
            merged
                .sorted { $0.publishedAt > $1.publishedAt }
                .prefix(60)
        )
    }

    private static func loadEnabledCategories(from defaults: UserDefaults) -> Set<Category> {
        guard let rawValues = defaults.stringArray(forKey: DefaultsKey.enabledCategories) else {
            return Set(Category.allCases)
        }

        let categories = rawValues.compactMap(Category.init(rawValue:))
        return Set(categories)
    }

    private static func includes(_ release: ReleaseItem, in scope: ReleaseFeedScope) -> Bool {
        switch scope {
        case .macApp:
            isMacAppDisplayRelease(release)
        case .cli:
            isCLIDisplayRelease(release)
        case .githubReleases:
            release.source == .githubRelease
        }
    }

    private static func isCLIDisplayRelease(_ release: ReleaseItem) -> Bool {
        release.source != .githubRelease && release.categories.contains(.codexCLI)
    }

    private static func isMacAppDisplayRelease(_ release: ReleaseItem) -> Bool {
        release.source != .githubRelease && release.categories.contains(.codexApp)
    }

    private static func macVersionFamily(for version: String) -> String {
        version
            .split(separator: ".")
            .prefix(2)
            .joined(separator: ".")
    }

    private static func macRelease(_ release: ReleaseItem, matchesVersionFamily family: String) -> Bool {
        guard !family.isEmpty else {
            return false
        }

        return release.title.contains(family) ||
            release.version.contains(family) ||
            release.rawBody.contains(family)
    }
}

private enum DefaultsKey {
    static let notificationsEnabled = "notificationsEnabled"
    static let onlyShowWhenCodexRuns = "onlyShowWhenCodexRuns"
    static let enabledCategories = "enabledCategories"
}

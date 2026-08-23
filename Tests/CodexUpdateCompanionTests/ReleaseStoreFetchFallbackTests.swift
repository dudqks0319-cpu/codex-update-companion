import Foundation
import XCTest
@testable import CodexUpdateCompanionCore

@MainActor
final class ReleaseStoreFetchFallbackTests: XCTestCase {
    func testChangelogStillLoadsWhenGitHubFails() async throws {
        let changelogItem = release(id: "openai_changelog:goal-mode", source: .openAIChangelog)
        let store = makeStore(
            githubResult: .failure(TestFetchError.sourceFailed),
            changelogResult: .success([changelogItem])
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.releases.map(\.id), [changelogItem.id])
        XCTAssertNil(store.errorMessage)
    }

    func testGitHubStillLoadsWhenChangelogFails() async throws {
        let githubItem = release(id: "github_release:134", source: .githubRelease)
        let store = makeStore(
            githubResult: .success([githubItem]),
            changelogResult: .failure(TestFetchError.sourceFailed)
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.releases.map(\.id), [githubItem.id])
        XCTAssertNil(store.errorMessage)
    }

    func testBothFailuresKeepExistingCacheAndSetError() async throws {
        let cachedItem = release(id: "github_release:cached", source: .githubRelease)
        let cacheStore = temporaryCacheStore()
        try cacheStore.save([cachedItem])
        let store = makeStore(
            cacheStore: cacheStore,
            githubResult: .failure(TestFetchError.sourceFailed),
            changelogResult: .failure(TestFetchError.sourceFailed)
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.releases.map(\.id), [cachedItem.id])
        XCTAssertEqual(store.errorMessage, TestFetchError.sourceFailed.errorDescription)
    }

    func testMacAppDetailsPreferOfficialChangelogOverNewerGitHubTag() async throws {
        let githubTagOnlyItem = release(
            id: "github_release:alpha",
            source: .githubRelease,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_200),
            title: "Release 0.141.0-alpha.3"
        )
        let changelogItem = release(
            id: "openai_changelog:mac-app",
            source: .openAIChangelog,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_100),
            title: "Mac app update"
        )
        let store = makeStore(
            githubResult: .success([githubTagOnlyItem]),
            changelogResult: .success([changelogItem])
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.latestMacAppRelatedRelease?.id, githubTagOnlyItem.id)
        XCTAssertEqual(store.latestMacAppUpdateDetailsRelease?.id, changelogItem.id)
    }

    func testMacAppDetailsDoNotFallbackToGitHubRelease() async throws {
        let githubTagOnlyItem = release(
            id: "github_release:alpha",
            source: .githubRelease,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_200),
            title: "Release 0.141.0-alpha.3",
            categories: [.codexApp, .codexCLI]
        )
        let store = makeStore(
            githubResult: .success([githubTagOnlyItem]),
            changelogResult: .success([])
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.latestMacAppRelatedRelease?.id, githubTagOnlyItem.id)
        XCTAssertNil(store.latestMacAppUpdateDetailsRelease)
    }

    func testBuiltInNotesDoNotPolluteLatestGitHubRelease() async throws {
        let githubItem = release(
            id: "github_release:cli",
            source: .githubRelease,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_000),
            title: "Codex CLI"
        )
        let builtInItem = release(
            id: "chatgpt_release_note:ios",
            source: .chatGPTReleaseNote,
            publishedAt: Date(timeIntervalSince1970: 1_900_000_000),
            title: "ChatGPT for iOS"
        )
        let store = makeStore(
            githubResult: .success([githubItem]),
            changelogResult: .success([]),
            builtInReleaseNotes: [builtInItem]
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.latestGitHubRelease?.id, githubItem.id)
    }

    func testDefaultReleaseSectionsPreferMacAppAndHideCLIAndGitHubUpdates() async throws {
        let githubItem = release(
            id: "github_release:cli",
            source: .githubRelease,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_300),
            title: "Codex CLI",
            categories: [.codexCLI]
        )
        let macItem = release(
            id: "openai_changelog:mac",
            source: .openAIChangelog,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_200),
            title: "Mac app update",
            categories: [.codexApp]
        )
        let cliItem = release(
            id: "openai_changelog:cli",
            source: .openAIChangelog,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_150),
            title: "CLI update",
            categories: [.codexCLI]
        )
        let mobileItem = release(
            id: "chatgpt_release_note:ios",
            source: .chatGPTReleaseNote,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_100),
            title: "ChatGPT for iOS",
            categories: [.mobileApp]
        )
        let store = makeStore(
            githubResult: .success([githubItem]),
            changelogResult: .success([macItem, cliItem]),
            builtInReleaseNotes: [mobileItem]
        )

        await store.refresh(sendNotifications: false)

        XCTAssertEqual(store.visibleReleaseSections.map(\.id), ["mac_app"])
        XCTAssertEqual(store.visibleReleaseSections[0].releases.map(\.id), [macItem.id])
    }

    func testReleaseFeedSectionsShowCLIAndGitHubOnlyWhenSelected() async throws {
        let githubItem = release(
            id: "github_release:cli",
            source: .githubRelease,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_300),
            title: "Codex CLI",
            categories: [.codexCLI]
        )
        let cliItem = release(
            id: "openai_changelog:cli",
            source: .openAIChangelog,
            publishedAt: Date(timeIntervalSince1970: 1_800_000_200),
            title: "CLI update",
            categories: [.codexCLI]
        )
        let store = makeStore(
            githubResult: .success([githubItem]),
            changelogResult: .success([cliItem])
        )

        await store.refresh(sendNotifications: false)

        XCTAssertTrue(store.visibleReleaseSections.isEmpty)
        XCTAssertEqual(store.visibleReleaseSections(for: .cli).map(\.id), ["cli"])
        XCTAssertEqual(store.visibleReleaseSections(for: .cli)[0].releases.map(\.id), [cliItem.id])
        XCTAssertEqual(store.visibleReleaseSections(for: .githubReleases).map(\.id), ["github_releases"])
        XCTAssertEqual(store.visibleReleaseSections(for: .githubReleases)[0].releases.map(\.id), [githubItem.id])
    }

    func testMacFeedCountIncludesAvailableAppUpdateWithoutReleaseNote() async throws {
        let store = makeStore(
            githubResult: .success([]),
            changelogResult: .success([]),
            currentSnapshot: macUpdateAvailableSnapshot()
        )

        await store.refresh(sendNotifications: false)

        XCTAssertTrue(store.visibleReleaseSections.isEmpty)
        XCTAssertEqual(store.visibleReleaseCount(for: .macApp), 2)
    }

    func testMacFeedCountIncludesRecentAppcastHistoryWhenMacAppIsCurrent() async throws {
        let store = makeStore(
            githubResult: .success([]),
            changelogResult: .success([]),
            currentSnapshot: macUpToDateWithHistorySnapshot()
        )

        await store.refresh(sendNotifications: false)

        XCTAssertTrue(store.visibleReleaseSections.isEmpty)
        XCTAssertEqual(store.visibleReleaseCount(for: .macApp), 3)
    }

    func testMacAppHistoryUsesBuiltInDetailsWhenOfficialChangelogIsMissing() async throws {
        let snapshot = macUpToDateWithHistorySnapshot()
        let store = makeStore(
            githubResult: .success([]),
            changelogResult: .success([]),
            currentSnapshot: snapshot
        )

        await store.refresh(sendNotifications: false)

        let update = try XCTUnwrap(snapshot.recentMacAppUpdates.first)
        let release = try XCTUnwrap(store.macAppDetailsRelease(for: update))
        let digest = FriendlyReleaseDigestBuilder.digest(for: release)

        XCTAssertEqual(release.title, "Codex app 26.616")
        XCTAssertEqual(digest.sections.map(\.rawTitle), ["새 기능", "개선 및 버그 수정"])
        XCTAssertTrue(digest.changes.contains { $0.evidence.contains("Record & Replay") })
    }

    func testMacAppHistoryPrefersFetchedOfficialChangelogDetails() async throws {
        let snapshot = macUpToDateWithHistorySnapshot()
        let officialItem = release(
            id: "openai_changelog:codex-app-26-616-live",
            source: .openAIChangelog,
            publishedAt: Date(timeIntervalSince1970: 1_900_000_000),
            title: "Codex app 26.616",
            categories: [.codexApp, .newFeature]
        )
        let store = makeStore(
            githubResult: .success([]),
            changelogResult: .success([officialItem]),
            currentSnapshot: snapshot
        )

        await store.refresh(sendNotifications: false)

        let update = try XCTUnwrap(snapshot.recentMacAppUpdates.first)
        let release = try XCTUnwrap(store.macAppDetailsRelease(for: update))

        XCTAssertEqual(release.id, officialItem.id)
    }

    private func makeStore(
        cacheStore: ReleaseCacheStore? = nil,
        githubResult: Result<[ReleaseItem], Error>,
        changelogResult: Result<[ReleaseItem], Error>,
        builtInReleaseNotes: [ReleaseItem] = [],
        currentSnapshot: CodexInstallationSnapshot = FakeCodexVersionProvider.defaultSnapshot
    ) -> ReleaseStore {
        ReleaseStore(
            cacheStore: cacheStore ?? temporaryCacheStore(),
            githubService: FakeGitHubReleaseFetcher(result: githubResult),
            changelogService: FakeOpenAIChangelogFetcher(result: changelogResult),
            notificationService: FakeNotificationSender(),
            versionService: FakeCodexVersionProvider(snapshot: currentSnapshot),
            builtInReleaseNotes: builtInReleaseNotes,
            defaults: temporaryDefaults()
        )
    }

    private func temporaryCacheStore() -> ReleaseCacheStore {
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString, isDirectory: true)
            .appendingPathComponent("release-cache.json")
        return ReleaseCacheStore(fileURL: fileURL)
    }

    private func temporaryDefaults() -> UserDefaults {
        let suiteName = "CodexUpdateCompanionTests.\(UUID().uuidString)"
        return UserDefaults(suiteName: suiteName) ?? .standard
    }

    private func release(
        id: String,
        source: SourceType,
        publishedAt: Date = Date(timeIntervalSince1970: 1_800_000_000),
        title: String = "Test release",
        categories: [CodexUpdateCompanionCore.Category] = [.codexApp]
    ) -> ReleaseItem {
        ReleaseItem(
            id: id,
            source: source,
            version: "0.134.0",
            title: title,
            publishedAt: publishedAt,
            url: URL(string: "https://developers.openai.com/codex/changelog")!,
            rawBody: "Goal mode update",
            koreanSummary: "Goal 모드 업데이트",
            categories: categories,
            impactLevel: .medium
        )
    }

    private func macUpdateAvailableSnapshot() -> CodexInstallationSnapshot {
        CodexInstallationSnapshot(
            appVersion: "26.616.32156",
            appBuild: "4157",
            appPath: "/Applications/Codex.app",
            appLatestVersion: "26.700.10000",
            appLatestBuild: "4200",
            appUpdatePublishedAt: Date(timeIntervalSince1970: 1_800_000_000),
            appUpdateDownloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
            appUpdateFeedURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml"),
            appUpdateCheckFailed: false,
            appUpdateHistory: [
                CodexMacAppUpdate(
                    version: "26.700.10000",
                    build: "4200",
                    title: "Codex 26.700.10000",
                    summary: "Mac update details",
                    publishedAt: Date(timeIntervalSince1970: 1_800_000_000),
                    downloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
                    releaseNotesURL: URL(string: "https://developers.openai.com/codex/changelog"),
                    appcastURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml")!
                ),
                CodexMacAppUpdate(
                    version: "26.650.10000",
                    build: "4180",
                    title: "Codex 26.650.10000",
                    summary: nil,
                    publishedAt: Date(timeIntervalSince1970: 1_799_900_000),
                    downloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
                    appcastURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml")!
                )
            ],
            cliVersion: nil,
            cliPath: nil,
            cliResolvedPath: nil,
            cliInstallMethod: nil,
            cliUpdateCommand: nil,
            checkedAt: Date(timeIntervalSince1970: 1_800_000_000)
        )
    }

    private func macUpToDateWithHistorySnapshot() -> CodexInstallationSnapshot {
        CodexInstallationSnapshot(
            appVersion: "26.616.32156",
            appBuild: "4157",
            appPath: "/Applications/Codex.app",
            appLatestVersion: "26.616.32156",
            appLatestBuild: "4157",
            appUpdatePublishedAt: Date(timeIntervalSince1970: 1_803_000_000),
            appUpdateDownloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
            appUpdateFeedURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml"),
            appUpdateCheckFailed: false,
            appUpdateHistory: [
                CodexMacAppUpdate(
                    version: "26.616.32156",
                    build: "4157",
                    title: "26.616.32156",
                    summary: nil,
                    publishedAt: Date(timeIntervalSince1970: 1_803_000_000),
                    downloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
                    appcastURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml")!
                ),
                CodexMacAppUpdate(
                    version: "26.616.31447",
                    build: "4133",
                    title: "26.616.31447",
                    summary: nil,
                    publishedAt: Date(timeIntervalSince1970: 1_802_900_000),
                    downloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
                    appcastURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml")!
                ),
                CodexMacAppUpdate(
                    version: "26.616.30709",
                    build: "4108",
                    title: "26.616.30709",
                    summary: nil,
                    publishedAt: Date(timeIntervalSince1970: 1_802_800_000),
                    downloadURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/Codex.zip"),
                    appcastURL: URL(string: "https://persistent.oaistatic.com/codex-app-prod/appcast.xml")!
                )
            ],
            cliVersion: nil,
            cliPath: nil,
            cliResolvedPath: nil,
            cliInstallMethod: nil,
            cliUpdateCommand: nil,
            checkedAt: Date(timeIntervalSince1970: 1_803_000_000)
        )
    }
}

private struct FakeGitHubReleaseFetcher: GitHubReleaseFetching {
    let result: Result<[ReleaseItem], Error>

    func fetchLatestReleases() async throws -> [ReleaseItem] {
        try result.get()
    }
}

private struct FakeOpenAIChangelogFetcher: OpenAIChangelogFetching {
    let result: Result<[ReleaseItem], Error>

    func fetchLatestEntries() async throws -> [ReleaseItem] {
        try result.get()
    }
}

private struct FakeCodexVersionProvider: CodexVersionProviding {
    static let defaultSnapshot = CodexInstallationSnapshot(
        appVersion: nil,
        appBuild: nil,
        appPath: nil,
        appLatestVersion: nil,
        appLatestBuild: nil,
        appUpdatePublishedAt: nil,
        appUpdateDownloadURL: nil,
        appUpdateFeedURL: nil,
        appUpdateCheckFailed: false,
        cliVersion: nil,
        cliPath: nil,
        cliResolvedPath: nil,
        cliInstallMethod: nil,
        cliUpdateCommand: nil,
        checkedAt: Date(timeIntervalSince1970: 1_800_000_000)
    )

    let snapshot: CodexInstallationSnapshot

    func currentSnapshot() async -> CodexInstallationSnapshot {
        snapshot
    }
}

private struct FakeNotificationSender: NotificationSending {
    func requestAuthorization() async -> Bool {
        true
    }

    func notifyNewReleases(_ releases: [ReleaseItem], enabled: Bool) async {}
}

private enum TestFetchError: LocalizedError {
    case sourceFailed

    var errorDescription: String? {
        "source failed"
    }
}

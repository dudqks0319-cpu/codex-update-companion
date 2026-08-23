import Foundation

public enum CodexAppUpdateState: Equatable {
    case unknown
    case upToDate
    case updateAvailable
    case newerThanFeed
}

public struct CodexMacAppUpdate: Equatable {
    public var version: String
    public var build: String
    public var title: String?
    public var summary: String?
    public var publishedAt: Date?
    public var downloadURL: URL?
    public var releaseNotesURL: URL?
    public var appcastURL: URL

    public init(
        version: String,
        build: String,
        title: String? = nil,
        summary: String? = nil,
        publishedAt: Date?,
        downloadURL: URL?,
        releaseNotesURL: URL? = nil,
        appcastURL: URL
    ) {
        self.version = version
        self.build = build
        self.title = title
        self.summary = summary
        self.publishedAt = publishedAt
        self.downloadURL = downloadURL
        self.releaseNotesURL = releaseNotesURL
        self.appcastURL = appcastURL
    }

    public var displayVersion: String {
        "\(version) (\(build))"
    }
}

public struct CodexInstallationSnapshot: Equatable {
    public var appVersion: String?
    public var appBuild: String?
    public var appPath: String?
    public var appLatestVersion: String?
    public var appLatestBuild: String?
    public var appUpdatePublishedAt: Date?
    public var appUpdateDownloadURL: URL?
    public var appUpdateFeedURL: URL?
    public var appUpdateCheckFailed: Bool
    public var appUpdateHistory: [CodexMacAppUpdate] = []
    public var cliVersion: String?
    public var cliPath: String?
    public var cliResolvedPath: String?
    public var cliInstallMethod: String?
    public var cliUpdateCommand: String?
    public var checkedAt: Date

    public var appDisplayVersion: String {
        if let appVersion, let appBuild, !appBuild.isEmpty {
            return "\(appVersion) (\(appBuild))"
        }
        return appVersion ?? L10n.t("state.unavailable")
    }

    public var cliDisplayVersion: String {
        cliVersion ?? L10n.t("state.unavailable")
    }

    public var appLatestDisplayVersion: String {
        if let appLatestVersion, let appLatestBuild, !appLatestBuild.isEmpty {
            return "\(appLatestVersion) (\(appLatestBuild))"
        }
        return appLatestVersion ?? L10n.t("state.unavailable")
    }

    public var appUpdateState: CodexAppUpdateState {
        guard let appBuild, let appLatestBuild else {
            return .unknown
        }

        if let currentBuild = Int(appBuild), let latestBuild = Int(appLatestBuild) {
            if currentBuild < latestBuild {
                return .updateAvailable
            }
            if currentBuild > latestBuild {
                return .newerThanFeed
            }
            return .upToDate
        }

        guard let appVersion, let appLatestVersion else {
            return .unknown
        }

        let comparison = appVersion.compare(appLatestVersion, options: .numeric)
        switch comparison {
        case .orderedAscending:
            return .updateAvailable
        case .orderedDescending:
            return .newerThanFeed
        case .orderedSame:
            return .upToDate
        }
    }

    public var isMacAppUpdateAvailable: Bool {
        appUpdateState == .updateAvailable
    }

    public var pendingMacAppUpdates: [CodexMacAppUpdate] {
        guard isMacAppUpdateAvailable else {
            return []
        }

        return appUpdateHistory.filter { update in
            if let appBuild, let currentBuild = Int(appBuild), let updateBuild = Int(update.build) {
                return updateBuild > currentBuild
            }

            if let appVersion {
                return appVersion.compare(update.version, options: .numeric) == .orderedAscending
            }

            return true
        }
    }

    public var recentMacAppUpdates: [CodexMacAppUpdate] {
        Array(appUpdateHistory.prefix(8))
    }
}

import Foundation

public enum ReleaseClassifier {
    public static func categories(for text: String) -> [Category] {
        let haystack = text.lowercased()
        var categories = Set<Category>()

        if containsAny(haystack, ["desktop", "mac app", "macos", "app-server", "codex app", "app server", "browser use", "computer use", "dock icon", "unread chat", "developer mode"]) {
            categories.insert(.codexApp)
        }
        if containsAny(haystack, ["ios", "iphone", "mobile", "chatgpt for ios", "모바일", "아이폰"]) {
            categories.insert(.mobileApp)
        }
        if containsAny(haystack, ["cli", "tui", "npm", "cargo", "terminal", "command line", "profile", "slash command", "/init", "/goal"]) {
            categories.insert(.codexCLI)
        }
        if containsAny(haystack, ["ide", "vscode", "jetbrains", "extension"]) {
            categories.insert(.ide)
        }
        if containsAny(haystack, ["github review", "pull request", "code review", "review"]) {
            categories.insert(.githubReview)
        }
        if containsAny(haystack, ["sandbox", "seatbelt", "network proxy", "read-only", "permission profile", "approval mode", "approval feedback"]) {
            categories.insert(.sandbox)
        }
        if containsAny(haystack, ["permission", "auth", "oauth", "login", "access token", "least privilege", "mfa"]) {
            categories.insert(.permission)
        }
        if containsAny(haystack, ["security", "cve", "vulnerability", "patched", "exploit", "secret"]) {
            categories.insert(.security)
        }
        if containsAny(haystack, ["fix", "fixed", "bug", "crash", "regression", "flake", "retry", "reconnect", "recovery", "diagnostics", "reliability", "reduced", "restoration"]) {
            categories.insert(.bugFix)
        }
        if containsAny(haystack, ["feat", "feature", "added", "new ", "support ", "introduce", "developer mode", "rate-limit", "referral", "customizable", "unread chats"]) {
            categories.insert(.newFeature)
        }
        if containsAny(haystack, ["breaking", "migration", "removed", "deprecated", "reject", "no longer"]) {
            categories.insert(.breakingChange)
        }

        if categories.isEmpty {
            categories.insert(.codexCLI)
        }

        return categories.sorted { $0.rawValue < $1.rawValue }
    }

    public static func impactLevel(for text: String, categories: [Category]) -> ImpactLevel {
        let haystack = text.lowercased()

        if categories.contains(.security), containsAny(haystack, ["critical", "exploit", "credential", "secret"]) {
            return .critical
        }
        if categories.contains(.breakingChange) || categories.contains(.security) || categories.contains(.permission) {
            return .high
        }
        if categories.contains(.sandbox) || categories.contains(.newFeature) || categories.contains(.bugFix) {
            return .medium
        }
        return .low
    }

    private static func containsAny(_ haystack: String, _ needles: [String]) -> Bool {
        needles.contains { haystack.contains($0) }
    }
}

public enum KoreanSummaryBuilder {
    public static func summary(version: String, title: String, body: String, categories: [Category], impact: ImpactLevel) -> String {
        let digest = FriendlyReleaseDigestBuilder.digest(
            version: version,
            title: title,
            body: body,
            categories: categories,
            impact: impact
        )

        return digest.changes
            .prefix(3)
            .enumerated()
            .map { index, change in
                L10n.t("summary.changeLine", index + 1, change.areaTitle, change.kindTitle, change.plainDetail)
            }
            .joined(separator: "\n")
    }
}

public enum FriendlyChangeKind: String, Equatable {
    case securityFix
    case permissionChange
    case sandboxChange
    case bugFix
    case newFeature
    case breakingChange
    case general

    var title: String {
        switch self {
        case .securityFix:
            L10n.t("change.kind.securityFix")
        case .permissionChange:
            L10n.t("change.kind.permissionChange")
        case .sandboxChange:
            L10n.t("change.kind.sandboxChange")
        case .bugFix:
            L10n.t("change.kind.bugFix")
        case .newFeature:
            L10n.t("change.kind.newFeature")
        case .breakingChange:
            L10n.t("change.kind.breakingChange")
        case .general:
            L10n.t("change.kind.general")
        }
    }
}

public struct FriendlyChange: Identifiable, Equatable {
    public var id: String
    public var areaTitle: String
    public var kind: FriendlyChangeKind
    public var kindTitle: String
    public var plainDetail: String
    public var whyItMatters: String
    public var howToUse: [String]
    public var whereToCheck: String
    public var evidence: String
}

public struct FriendlyChangeSection: Identifiable, Equatable {
    public var id: String
    public var title: String
    public var rawTitle: String
    public var changes: [FriendlyChange]
}

public struct FriendlyReleaseDigest: Equatable {
    public var sections: [FriendlyChangeSection]

    public var changes: [FriendlyChange] {
        sections.flatMap(\.changes)
    }

    public var securityRelatedChanges: [FriendlyChange] {
        changes.filter { change in
            [.securityFix, .permissionChange, .sandboxChange, .breakingChange].contains(change.kind)
        }
    }

    public var bugFixChanges: [FriendlyChange] {
        changes.filter { $0.kind == .bugFix }
    }

    public func previewChanges(limit: Int) -> [FriendlyChange] {
        guard limit > 0 else {
            return []
        }

        var selected: [FriendlyChange] = []
        var selectedIDs = Set<String>()

        for section in sections {
            guard let firstChange = section.changes.first else {
                continue
            }
            selected.append(firstChange)
            selectedIDs.insert(firstChange.id)
            if selected.count == limit {
                return selected
            }
        }

        for change in changes where !selectedIDs.contains(change.id) {
            selected.append(change)
            if selected.count == limit {
                break
            }
        }

        return selected
    }
}

public extension FriendlyChange {
    var userBenefitTitle: String {
        let lower = evidence.lowercased()

        if plainDetail == L10n.t("change.sparseRelease.detail") {
            return L10n.t("benefit.sparse")
        }
        if lower.contains("record & replay") || lower.contains("시연한 작업") {
            return "시연한 작업을 재사용 가능한 skill로 만들 수 있어요"
        }
        if lower.contains("자동화 실행 기록") || (lower.contains("automation") && lower.contains("bulk")) {
            return "자동화 기록을 한 번에 정리할 수 있어요"
        }
        if lower.contains("ssh") && (lower.contains("deep link") || lower.contains("연결 관리")) {
            return "SSH 연결 관리 화면으로 바로 이동할 수 있어요"
        }
        if lower.contains("browser use") && (lower.contains("탭 라우팅") || lower.contains("visible-tab")) {
            return "Browser Use 세션 이동이 더 안정적이에요"
        }
        if lower.contains("워크스페이스 파일") || lower.contains("file browser") {
            return "워크스페이스 파일을 바로 확인할 수 있어요"
        }
        if lower.contains("디렉터리 선택기") || lower.contains("directory picker") {
            return "스레드 시작 폴더를 직접 고를 수 있어요"
        }
        if lower.contains("diff") && (lower.contains("펼치") || lower.contains("접기") || lower.contains("expand")) {
            return "Diff 리뷰를 한 번에 정리할 수 있어요"
        }
        if lower.contains("mcp") && (lower.contains("승인") || lower.contains("approval")) {
            return "MCP 승인 범위를 더 세밀하게 고를 수 있어요"
        }
        if lower.contains("latex") {
            return "수식과 기술 문서가 더 읽기 쉬워져요"
        }
        if lower.contains("실행 상태") || lower.contains("서브에이전트 상태") {
            return "작업 상태를 더 빨리 구분할 수 있어요"
        }
        if lower.contains("페어링") || lower.contains("온보딩") {
            return "기기 연결 흐름이 덜 헷갈려요"
        }
        if lower.contains("작업 복구") || lower.contains("재연결") {
            return "끊긴 작업을 더 안정적으로 이어갈 수 있어요"
        }
        if lower.contains("프로필") || lower.contains("설정 화면") {
            return "프로필과 설정 화면이 더 정돈돼요"
        }
        if lower.contains("메시지") || lower.contains("transcript") {
            return "대화 화면을 더 편하게 읽을 수 있어요"
        }
        if lower.contains("/usage") || lower.contains("usage views") || lower.contains("token activity") {
            return L10n.t("benefit.usageViews")
        }
        if lower.contains("goal") || lower.contains("/goal") {
            return L10n.t("benefit.goal")
        }
        if lower.contains("/import") || lower.contains("selectively importing") || lower.contains("claude code") {
            return L10n.t("benefit.import")
        }
        if lower.contains("unified mentions menu") || lower.contains("typing `@`") || lower.contains("typing @") {
            return L10n.t("benefit.mentions")
        }
        if lower.contains("developer mode") || lower.contains("browser use") {
            return L10n.t("benefit.browserUse")
        }
        if lower.contains("search across local conversation history") {
            return L10n.t("benefit.localSearch")
        }
        if lower.contains("scheduled automations") || lower.contains("approval mode") {
            return L10n.t("benefit.automationApproval")
        }

        switch kind {
        case .securityFix:
            return L10n.t("benefit.security")
        case .permissionChange:
            return L10n.t("benefit.permission")
        case .sandboxChange:
            return L10n.t("benefit.sandbox")
        case .bugFix:
            return L10n.t("benefit.bugFix")
        case .newFeature:
            return L10n.t("benefit.newFeature")
        case .breakingChange:
            return L10n.t("benefit.breaking")
        case .general:
            return L10n.t("benefit.general")
        }
    }

    var primaryHowToUse: String {
        howToUse.first ?? L10n.t("release.actionFallback")
    }
}

public enum FriendlyReleaseDigestBuilder {
    public static func digest(for item: ReleaseItem) -> FriendlyReleaseDigest {
        digest(
            version: item.version,
            title: item.title,
            body: item.rawBody,
            categories: item.categories,
            impact: item.impactLevel
        )
    }

    static func digest(
        version: String,
        title: String,
        body: String,
        categories: [Category],
        impact: ImpactLevel
    ) -> FriendlyReleaseDigest {
        let sections = markdownSections(from: body)
        var friendlySections: [FriendlyChangeSection] = sections.enumerated().compactMap { sectionIndex, section in
            let changes = section.lines.enumerated().map { lineIndex, line in
                change(
                    version: version,
                    sectionIndex: sectionIndex,
                    lineIndex: lineIndex,
                    sectionTitle: section.title,
                    line: line,
                    categories: categories
                )
            }

            guard !changes.isEmpty else {
                return nil
            }

            return FriendlyChangeSection(
                id: "\(version)-section-\(sectionIndex)-\(section.title)",
                title: displayTitle(forSection: section.title),
                rawTitle: section.title,
                changes: mergeSimilar(changes, limit: 120)
            )
        }

        if friendlySections.isEmpty {
            friendlySections = [
                FriendlyChangeSection(
                    id: "\(version)-fallback-section",
                    title: L10n.t("section.summary"),
                    rawTitle: "Summary",
                    changes: fallbackChanges(version: version, title: title, categories: categories, impact: impact)
                )
            ]
        }

        return FriendlyReleaseDigest(sections: friendlySections)
    }

    private static func change(
        version: String,
        sectionIndex: Int,
        lineIndex: Int,
        sectionTitle: String,
        line: String,
        categories: [Category]
    ) -> FriendlyChange {
        let kind = kind(for: line, sectionTitle: sectionTitle, categories: categories)
        let area = areaTitle(for: line, categories: categories)

        return FriendlyChange(
            id: "\(version)-\(sectionIndex)-\(lineIndex)-\(area)-\(kind.rawValue)",
            areaTitle: area,
            kind: kind,
            kindTitle: kind.title,
            plainDetail: plainDetail(for: line, kind: kind),
            whyItMatters: whyItMatters(for: line, kind: kind),
            howToUse: howToUse(for: line, kind: kind),
            whereToCheck: whereToCheck(for: line, area: area),
            evidence: line
        )
    }

    private static func fallbackChanges(
        version: String,
        title: String,
        categories: [Category],
        impact: ImpactLevel
    ) -> [FriendlyChange] {
        let kind = fallbackKind(categories: categories, impact: impact)
        let area = primaryAreaTitle(categories)
        return [
            FriendlyChange(
                id: "\(version)-fallback-\(area)-\(kind.rawValue)",
                areaTitle: area,
                kind: kind,
                kindTitle: kind.title,
                plainDetail: L10n.t("change.fallback.detail", title),
                whyItMatters: L10n.t("change.fallback.why"),
                howToUse: [L10n.t("change.fallback.use1"), L10n.t("change.fallback.use2")],
                whereToCheck: L10n.t("where.originalSources"),
                evidence: title
            )
        ]
    }

    private static func mergeSimilar(_ changes: [FriendlyChange], limit: Int) -> [FriendlyChange] {
        var seen = Set<String>()
        var merged: [FriendlyChange] = []

        for change in changes {
            let key = "\(change.areaTitle)-\(change.kind.rawValue)-\(change.plainDetail)"
            guard !seen.contains(key) else {
                continue
            }
            seen.insert(key)
            merged.append(change)
        }

        return Array(merged.prefix(limit))
    }

    private static func kind(for line: String, sectionTitle: String, categories: [Category]) -> FriendlyChangeKind {
        let lower = line.lowercased()
        let section = sectionTitle.lowercased()

        if containsAny(lower, ["/usage", "usage views", "token activity", "/import", "selectively importing", "claude code", "unified mentions menu", "typing `@`", "typing @"]) {
            return .newFeature
        }
        if containsAny(lower, ["security", "cve", "vulnerability", "exploit", "credential", "secret", "보안", "취약", "민감정보"]) {
            return .securityFix
        }
        if containsAny(lower, ["permission", "auth", "oauth", "login", "token", "access", "승인", "권한", "로그인"]) {
            return .permissionChange
        }
        if containsAny(lower, ["sandbox", "seatbelt", "read-only", "network proxy", "managed network proxy"]) {
            return .sandboxChange
        }
        if containsAny(lower, ["fix", "fixed", "bug", "crash", "regression", "reconnect", "retry", "incorrect", "case-insensitive", "overlap", "reduced", "restoration", "recovery", "diagnostics", "reliability", "faster", "stable", "flaky", "수정", "문제", "오류", "멈추", "중복", "개선됨", "좋아짐", "안정", "복구", "재연결"]) {
            return .bugFix
        }
        if containsAny(lower, ["breaking", "removed", "deprecated", "migration", "no longer"]) {
            return .breakingChange
        }
        if containsAny(lower, ["add", "added", "new", "support", "search", "preview", "introduce", "goal", "developer mode", "customizable", "unread chats", "rate-limit", "/init", "let", "추가", "새 기능", "지원", "선택기", "브라우저", "렌더링"]) || containsAny(section, ["새 기능"]) {
            return .newFeature
        }
        if containsAny(section, ["bug", "fix", "performance", "improvement", "개선", "수정", "버그"]) || containsAny(lower, ["improved", "made"]) {
            return .bugFix
        }

        return fallbackKind(categories: categories, impact: .low)
    }

    private static func fallbackKind(categories: [Category], impact: ImpactLevel) -> FriendlyChangeKind {
        if categories.contains(.security) {
            return .securityFix
        }
        if categories.contains(.permission) {
            return .permissionChange
        }
        if categories.contains(.sandbox) {
            return .sandboxChange
        }
        if categories.contains(.bugFix) {
            return .bugFix
        }
        if categories.contains(.breakingChange) || impact >= .high {
            return .breakingChange
        }
        if categories.contains(.newFeature) {
            return .newFeature
        }
        return .general
    }

    private static func areaTitle(for line: String, categories: [Category]) -> String {
        let lower = line.lowercased()

        if containsAny(lower, ["goal", "/goal", "objective", "acceptance criteria", "goal timer", "active goal"]) {
            return "Goal"
        }
        if containsAny(lower, ["워크스페이스 파일", "디렉터리 선택기", "workspace", "file browser", "directory picker"]) {
            return "파일/워크스페이스"
        }
        if containsAny(lower, ["diff", "리뷰"]) {
            return "Diff 리뷰"
        }
        if containsAny(lower, ["latex", "수식", "기술 문서"]) {
            return "수식/문서"
        }
        if containsAny(lower, ["실행 상태", "대기 중인 프롬프트", "사이드 채팅", "서브에이전트 상태"]) {
            return "상태 표시"
        }
        if containsAny(lower, ["페어링", "온보딩", "수동 페어링"]) {
            return "페어링"
        }
        if containsAny(lower, ["작업 복구", "재연결", "호스트별 새로고침", "스레드 성능"]) {
            return "복구/연결"
        }
        if containsAny(lower, ["프로필", "설정 화면", "활동 기록"]) {
            return "프로필/설정"
        }
        if containsAny(lower, ["메시지", "transcript", "rate limit"]) {
            return "메시지"
        }
        if containsAny(lower, ["ios", "iphone", "mobile", "모바일"]) {
            return "모바일 앱"
        }
        if containsAny(lower, ["cli", "tui", "terminal", "command line", "npm", "profile", "powershell", "curl", "cargo", "just test", "/init", "slash command"]) {
            return "CLI"
        }
        if containsAny(lower, ["desktop", "mac app", "macos", "app-server", "app server", "local conversation", "conversation history", "result preview", "browser use", "developer mode", "dock icon", "computer use", "unread chat", "command menu", "background agent", "sidebar", "codex mobile"]) {
            return L10n.t("area.macApp")
        }
        if containsAny(lower, ["ide", "vscode", "jetbrains", "extension"]) {
            return "IDE"
        }
        if containsAny(lower, ["github review", "pull request", "pr review", "code review"]) {
            return L10n.t("area.githubReview")
        }
        if containsAny(lower, ["mcp", "connector", "tool schema", "hook", "extension", "subagent", "read-only", "readonlyhint", "plugin", "skill"]) {
            return L10n.t("area.extensionsTools")
        }
        if containsAny(lower, ["packaging", "artifact", "dotslash", "release-build", "v8", "zsh"]) {
            return L10n.t("area.packaging")
        }
        if containsAny(lower, ["trace", "analytics", "websocket", "compaction", "turnstarted"]) {
            return L10n.t("area.remoteAnalytics")
        }
        if containsAny(lower, ["sandbox", "permission", "auth", "login", "mfa", "approval"]) {
            return L10n.t("area.securityPermissions")
        }

        return primaryAreaTitle(categories)
    }

    private static func primaryAreaTitle(_ categories: [Category]) -> String {
        if categories.contains(.codexApp) {
            return L10n.t("area.macApp")
        }
        if categories.contains(.codexCLI) {
            return "CLI"
        }
        if categories.contains(.mobileApp) {
            return "모바일 앱"
        }
        if categories.contains(.ide) {
            return "IDE"
        }
        if categories.contains(.githubReview) {
            return L10n.t("area.githubReview")
        }
        if categories.contains(.sandbox) || categories.contains(.permission) || categories.contains(.security) {
            return L10n.t("area.securityPermissions")
        }
        return "Codex"
    }

    private static func plainDetail(for line: String, kind: FriendlyChangeKind) -> String {
        let lower = line.lowercased()

        if isSparseReleaseLine(line) {
            return L10n.t("change.sparseRelease.detail")
        }

        guard L10n.prefersKorean else {
            return L10n.t("plain.generic", kind.title, line)
        }

        if containsKorean(line) {
            return readableKoreanDetail(from: line)
        }

        if lower.contains("developer mode") {
            return "Browser use에서 개발자 모드를 쓸 수 있게 했습니다. Codex가 성능, 네트워크, 콘솔 오류, 페이지 상태를 더 깊게 확인할 수 있습니다."
        }
        if lower.contains("/init") {
            return "앱 입력창에서도 `/init`으로 프로젝트 지침 파일을 만들 수 있게 했습니다."
        }
        if lower.contains("rate-limit reset") || lower.contains("referral") {
            return "Plus/Pro 사용자는 사용량 제한 초기화를 더 유연하게 관리할 수 있고, 일부 사용자는 초대 프로그램으로 추가 리셋이나 크레딧을 받을 수 있습니다."
        }
        if lower.contains("dock icon") {
            return "macOS Dock 아이콘을 라이트/다크 Codex 스타일로 바꿀 수 있게 했습니다."
        }
        if lower.contains("unread chats") {
            return "읽지 않은 채팅을 명령 메뉴에서 바로 찾고 최근 항목으로 이동하기 쉬워졌습니다."
        }
        if lower.contains("computer use") && lower.contains("enterprise") {
            return "일부 Enterprise 환경에서 Computer Use 사용 범위와 앱별 접근 제어가 확대되었습니다."
        }
        if lower.contains("browser use") && lower.contains("2x faster") {
            return "Browser use가 최대 2배까지 빨라지도록 CDP와 DOM 스냅샷 처리가 최적화되었습니다."
        }
        if lower.contains("activity summaries") || lower.contains("completed chats") {
            return "명령, 브라우저, 통합, 소스 활동 요약이 더 이해하기 쉬워지고 완료된 채팅의 산출물 표시가 개선되었습니다."
        }
        if lower.contains("/usage") || lower.contains("usage views") || lower.contains("token activity") {
            return "사용량을 하루별, 주별, 누적 기준으로 나눠 볼 수 있게 했습니다. 내가 Codex를 얼마나 쓰고 있는지 확인하기 쉬워졌습니다."
        }
        if lower.contains("/import") || lower.contains("selectively importing") || lower.contains("claude code") {
            return "Claude Code에서 쓰던 설정, 프로젝트 구성, 최근 채팅을 필요한 것만 골라 Codex로 가져올 수 있게 했습니다."
        }
        if lower.contains("unified mentions menu") || lower.contains("typing `@`") || lower.contains("typing @") {
            return "`@`를 입력하면 파일, 플러그인, 스킬을 한 메뉴에서 바로 찾을 수 있게 했습니다."
        }
        if lower.contains("usage-limit") || lower.contains("usage limit") || lower.contains("reset timing") {
            return "사용량 제한 오류에 요금제, 워크스페이스, 리셋 시간 안내가 함께 표시되어 무엇을 조정해야 하는지 더 빨리 알 수 있습니다."
        }
        if lower.contains("approval feedback") || lower.contains("cmd") && lower.contains("enter") {
            return "승인 피드백을 `Cmd`+`Enter` 또는 `Ctrl`+`Enter`로 빠르게 제출할 수 있게 했습니다."
        }
        if lower.contains("download handling") || lower.contains("developer mode recovery") {
            return "Browser use 다운로드 처리와 Developer mode 복구/진단 흐름에서 생기던 문제를 줄였습니다."
        }
        if lower.contains("scheduled automations") {
            return "예약 자동화가 선택한 승인 모드를 제대로 따르도록 수정했습니다."
        }
        if lower.contains("manual project ordering") || lower.contains("browser tab dragging") || lower.contains("thread mentions") {
            return "프로젝트 정렬, 브라우저 탭 드래그, MCP 앱 크기, ChatGPT 스레드 멘션 클릭 같은 UI 오류를 수정했습니다."
        }
        if lower.contains("background agent") || lower.contains("qr pairing") || lower.contains("remote-control mfa") || lower.contains("updater prompts") {
            return "백그라운드 에이전트 탭 복원, PR 메시지 생성, 모바일 QR 연결, 원격 제어 MFA, 업데이트 안내 같은 여러 안정성 문제를 고쳤습니다."
        }
        if lower.contains("goal timer overlap") {
            return "좁은 화면에서 Goal 타이머가 다른 UI와 겹쳐 보이던 문제를 수정했습니다."
        }
        if lower.contains("active goal") && lower.contains("unread notifications") {
            return "Goal이 계속 실행 중일 때 읽지 않은 알림이 과하게 늘어나는 문제를 줄였습니다."
        }
        if lower.contains("review diff ordering") {
            return "리뷰 화면의 diff 순서가 파일 트리 순서와 더 일관되게 보이도록 수정했습니다."
        }
        if lower.contains("translucent backdrops") || lower.contains("windows 10") {
            return "반투명 배경을 지원하지 않는 환경에서도 창 렌더링이 더 안정적으로 보이도록 개선했습니다."
        }
        if lower.contains("search across local conversation history") {
            return "내 Mac에 있는 Codex 대화 기록을 검색하고 결과 미리보기를 볼 수 있게 했습니다."
        }
        if lower.contains("goal") || lower.contains("/goal") {
            return "작업 목표를 Codex 안에 저장하고, 완료 기준과 진행 상태를 추적할 수 있게 한 기능입니다."
        }
        if lower.contains("case-insensitive") {
            return "검색할 때 대소문자 차이 때문에 결과가 빠지는 문제를 줄였습니다."
        }
        if lower.contains("--profile") || lower.contains("profile") {
            return "CLI, TUI, 샌드박스 권한 흐름에서 사용할 기본 프로필 선택 방식이 `--profile` 중심으로 정리되었습니다."
        }
        if lower.contains("mcp") && lower.contains("oauth") {
            return "MCP 서버를 추가하거나 연결할 때 서버별 환경값과 OAuth 옵션을 더 명확하게 지정할 수 있게 했습니다."
        }
        if lower.contains("$ref") || lower.contains("$defs") || lower.contains("tool schema") {
            return "커넥터 도구 스키마가 큰 경우에도 구조를 유지하고 압축해 도구 노출이 더 안정적으로 동작하게 했습니다."
        }
        if lower.contains("readonlyhint") || lower.contains("read-only") {
            return "읽기 전용 MCP 도구는 서로 충돌 위험이 낮을 때 동시에 실행될 수 있게 했습니다."
        }
        if lower.contains("hook") || lower.contains("extension") || lower.contains("subagent") {
            return "확장 도구와 후크가 대화 기록이나 하위 에이전트 정보를 더 많이 받아 상황에 맞게 동작할 수 있게 했습니다."
        }
        if lower.contains("reconnect") {
            return "네트워크가 끊겼다가 다시 연결될 때 생기던 오류를 줄였습니다."
        }
        if lower.contains("remote compaction") || lower.contains("remote control") || lower.contains("websocket") {
            return "원격 세션, 웹소켓 연결, 압축 스트림이 실패했을 때 재연결과 재시도가 더 안정적으로 동작하게 했습니다."
        }
        if lower.contains("windows") && lower.contains("tui") {
            return "Windows 터미널에서 TUI 화면이 깨져 보일 수 있는 렌더링 문제를 수정했습니다."
        }
        if lower.contains("usage-limit") || lower.contains("spend-cap") || lower.contains("credit") {
            return "크레딧이나 지출 한도에 걸렸을 때 어느 작업공간의 제한인지 더 구체적으로 보여줍니다."
        }
        if lower.contains("icon asset") {
            return "플러그인 스킬이 공통 아이콘 에셋을 재사용할 수 있게 해 표시 누락 가능성을 줄였습니다."
        }
        if lower.contains("managed network proxy") || lower.contains("node env proxy") {
            return "Node 기반 도구도 Codex가 관리하는 네트워크 프록시 설정을 따르도록 수정했습니다."
        }
        if lower.contains("curl") || lower.contains("powershell") {
            return "README에 curl과 PowerShell 설치 경로가 추가되어 설치 방법을 찾기 쉬워졌습니다."
        }
        if lower.contains("just test") || lower.contains("cargo test") {
            return "저장소 로컬 테스트는 `cargo test`를 직접 치기보다 `just test`를 우선 쓰도록 문서가 정리되었습니다."
        }
        if lower.contains("packaging") || lower.contains("artifact") || lower.contains("dotslash") || lower.contains("zsh") {
            return "릴리스 패키징과 플랫폼별 배포 아티팩트 생성 흐름이 정리되었습니다."
        }
        if lower.contains("v8 artifact") {
            return "Codex가 생성한 V8 아티팩트를 릴리스 빌드에 포함할 수 있게 했습니다."
        }
        if lower.contains("benchmark") || lower.contains("fixture") {
            return "성능 측정과 스키마 정책 검증을 위한 테스트 자료가 추가되었습니다."
        }
        if lower.contains("trace") || lower.contains("analytics") {
            return "웹소켓 요청, 턴 시작, 원격 압축 같은 내부 동작을 추적하고 분석하는 정보가 늘었습니다."
        }
        if lower.contains("crash") {
            return "앱이나 CLI가 비정상 종료되던 상황을 수정했습니다."
        }
        if lower.contains("sandbox") || lower.contains("seatbelt") {
            return "Codex가 명령을 실행할 때 허용/차단하는 범위를 조정했습니다."
        }
        if lower.contains("permission") || lower.contains("auth") || lower.contains("login") {
            return "로그인, 권한 요청, 접근 허용 방식과 관련된 동작을 조정했습니다."
        }
        if lower.contains("security") || lower.contains("vulnerability") || lower.contains("cve") {
            return "외부 접근, 취약점, 민감정보 노출 가능성과 관련된 보안 항목을 수정했습니다."
        }
        if lower.contains("removed") || lower.contains("deprecated") {
            return "기존에 쓰던 기능이나 옵션이 바뀌었거나 사라졌을 수 있습니다."
        }

        switch kind {
        case .securityFix:
            return "보안과 관련된 문제를 수정했습니다. 원문 항목을 함께 확인하세요: \(line)"
        case .permissionChange:
            return "권한 요청이나 접근 허용 방식이 바뀌었습니다. 원문 항목: \(line)"
        case .sandboxChange:
            return "명령 실행 제한이나 파일/네트워크 접근 범위가 바뀌었습니다. 원문 항목: \(line)"
        case .bugFix:
            return "사용 중 오류가 나던 동작을 수정했습니다. 원문 항목: \(line)"
        case .newFeature:
            return "새로 사용할 수 있는 기능이 추가되었습니다. 원문 항목: \(line)"
        case .breakingChange:
            return "기존 사용 방식이 달라질 수 있는 변경입니다. 원문 항목: \(line)"
        case .general:
            return "일반 개선 사항입니다. 원문 항목: \(line)"
        }
    }

    private static func whyItMatters(for line: String, kind: FriendlyChangeKind) -> String {
        let lower = line.lowercased()

        if isSparseReleaseLine(line) {
            return L10n.t("change.sparseRelease.why")
        }

        guard L10n.prefersKorean else {
            return L10n.t("why.generic", kind.title)
        }

        if lower.contains("record & replay") || lower.contains("시연한 작업") {
            return "반복 작업을 한 번 보여준 뒤 skill로 저장할 수 있으면, 같은 워크플로우를 매번 다시 설명하지 않아도 됩니다."
        }
        if lower.contains("자동화 실행 기록") || (lower.contains("automation") && lower.contains("bulk")) {
            return "자동화 기록이 쌓이면 필요한 실행만 찾기 어렵습니다. 일괄 읽음 처리와 보관은 기록 화면을 빠르게 정리하는 데 도움이 됩니다."
        }
        if lower.contains("ssh") && (lower.contains("deep link") || lower.contains("연결 관리")) {
            return "원격 호스트를 자주 오가면 연결 관리 화면까지 이동하는 단계가 줄어드는 것이 작업 속도에 바로 영향을 줍니다."
        }
        if lower.contains("browser use") && (lower.contains("탭 라우팅") || lower.contains("visible-tab")) {
            return "브라우저 세션이 로컬 초안에서 서버로 이동할 때 맥락이 유지되면, Codex가 보고 있던 탭과 주석을 잃을 가능성이 줄어듭니다."
        }
        if lower.contains("워크스페이스 파일") {
            return "모바일에서도 파일 내용을 먼저 보고 경로를 바로 연결할 수 있으면, 프롬프트에 필요한 컨텍스트를 빼먹을 가능성이 줄어듭니다."
        }
        if lower.contains("디렉터리 선택기") {
            return "새 스레드가 엉뚱한 폴더에서 시작되면 파일 탐색과 수정 범위가 헷갈립니다. 시작 위치를 직접 고르면 작업 범위가 더 분명해집니다."
        }
        if lower.contains("diff") {
            return "변경 파일이 많을 때 전체 Diff를 빠르게 펼치거나 접을 수 있으면 리뷰 흐름이 끊기지 않습니다."
        }
        if lower.contains("mcp") && lower.contains("승인") {
            return "MCP 작업은 외부 도구나 계정 권한과 연결될 수 있습니다. 허용 범위를 채팅 단위로 고를 수 있으면 안전하게 승인하기 쉽습니다."
        }
        if lower.contains("latex") {
            return "수식이 깨져 보이면 계산식이나 기술 문서의 의미를 확인하기 어렵습니다. 렌더링이 좋아지면 답변 검토 시간이 줄어듭니다."
        }
        if lower.contains("실행 상태") {
            return "여러 스레드, 사이드 채팅, 서브에이전트가 동시에 돌 때 현재 무엇이 실행 중인지 구분하는 것이 중요합니다."
        }
        if lower.contains("페어링") || lower.contains("온보딩") {
            return "연결 단계의 오류 메시지가 모호하면 사용자는 다시 입력해야 하는지, 호스트를 바꿔야 하는지 판단하기 어렵습니다."
        }
        if lower.contains("작업 복구") || lower.contains("재연결") {
            return "모바일 작업은 네트워크 전환이 잦기 때문에, 복구와 재연결이 안정적일수록 긴 작업을 이어가기 쉽습니다."
        }
        if lower.contains("프로필") || lower.contains("설정 화면") {
            return "프로필 공유, 활동 기록, 설정은 자주 확인하는 관리 화면이므로 정돈될수록 찾는 시간이 줄어듭니다."
        }
        if lower.contains("메시지") || lower.contains("transcript") {
            return "대화 화면이 정리되면 긴 답변, 제한 안내, 이전 메시지를 더 빨리 이해할 수 있습니다."
        }
        if lower.contains("goal") || lower.contains("/goal") {
            return "긴 작업을 하다 보면 Codex가 무엇을 완료해야 하는지 흐려질 수 있습니다. Goal은 목표와 완료 기준을 고정해서 중간에 방향이 틀어지는 일을 줄여줍니다."
        }
        if lower.contains("developer mode") || lower.contains("browser use") {
            return "웹앱을 고치거나 디버깅할 때 Codex가 화면만 보는 수준을 넘어 콘솔, 네트워크, 성능 단서를 함께 볼 수 있어 원인 파악이 빨라집니다."
        }
        if lower.contains("usage-limit") || lower.contains("rate-limit") {
            return "사용량 제한 메시지가 모호하면 사용자는 기다려야 하는지, 요금제나 워크스페이스를 바꿔야 하는지 판단하기 어렵습니다."
        }
        if lower.contains("/usage") || lower.contains("usage views") || lower.contains("token activity") {
            return "사용량을 눈으로 확인할 수 있으면 오늘 많이 썼는지, 이번 주에 얼마나 남았는지, 비용이나 제한을 걱정해야 하는지 판단하기 쉽습니다."
        }
        if lower.contains("/import") || lower.contains("selectively importing") || lower.contains("claude code") {
            return "기존 도구에서 쓰던 설정을 다시 손으로 옮기지 않아도 되므로 새 환경으로 넘어갈 때 시간이 줄어듭니다."
        }
        if lower.contains("unified mentions menu") || lower.contains("typing `@`") || lower.contains("typing @") {
            return "파일이나 스킬 이름을 정확히 기억하지 않아도 `@` 하나로 찾을 수 있어 작업 시작이 빨라집니다."
        }
        if lower.contains("scheduled automations") || lower.contains("approval mode") {
            return "자동화가 승인 모드를 무시하면 원하지 않는 작업이 진행될 수 있으므로, 승인 흐름 일관성은 안전과 직결됩니다."
        }
        if lower.contains("search across local conversation history") {
            return "예전에 Codex와 나눈 대화나 작업 근거를 다시 찾기 쉬워져, 업데이트 내용이나 이전 결정사항을 빠르게 확인할 수 있습니다."
        }
        if lower.contains("--profile") || lower.contains("profile") {
            return "프로필 설정을 여러 곳에서 다르게 해석하면 권한이나 샌드박스 동작이 헷갈릴 수 있습니다. 이번 변경은 선택 기준을 하나로 맞추는 성격입니다."
        }
        if lower.contains("mcp") || lower.contains("connector") || lower.contains("tool schema") {
            return "MCP나 커넥터를 쓰는 사용자는 도구 연결 실패, 스키마 오류, 인증 옵션 누락 같은 문제가 줄어들 수 있습니다."
        }
        if lower.contains("remote") || lower.contains("websocket") {
            return "원격 환경을 쓰는 경우 연결 끊김이나 인증 복구 뒤 작업을 다시 이어가는 안정성이 중요합니다."
        }
        if lower.contains("usage-limit") || lower.contains("spend-cap") || lower.contains("credit") {
            return "한도 초과 메시지가 구체적이면 어떤 워크스페이스에서 비용이나 사용량을 조정해야 하는지 빨리 알 수 있습니다."
        }
        if lower.contains("case-insensitive") {
            return "대문자/소문자를 정확히 기억하지 않아도 검색 결과가 더 잘 나옵니다."
        }
        if lower.contains("reconnect") {
            return "네트워크가 흔들릴 때 작업이 끊기거나 다시 시작해야 하는 상황을 줄입니다."
        }
        if lower.contains("sandbox") || lower.contains("seatbelt") {
            return "Codex가 로컬 명령을 어디까지 실행할 수 있는지에 영향을 주므로, 보안과 작업 편의성 모두에 관련됩니다."
        }
        if lower.contains("permission") || lower.contains("auth") || lower.contains("login") {
            return "로그인이나 권한 요청 흐름이 달라지면 기존에 허용되던 작업이 다시 승인을 요구할 수 있습니다."
        }

        switch kind {
        case .securityFix:
            return "민감정보 노출, 권한 우회, 외부 접근 같은 위험을 줄이는 데 관련됩니다."
        case .permissionChange:
            return "사용자가 무엇을 허용했는지 더 명확해지고, 불필요한 권한 사용을 줄일 수 있습니다."
        case .sandboxChange:
            return "Codex가 파일, 네트워크, 명령 실행에 접근하는 범위가 달라질 수 있습니다."
        case .bugFix:
            return "평소 쓰던 기능에서 오류나 중단이 줄어드는 체감 개선입니다."
        case .newFeature:
            return "새로운 작업 방식이나 더 빠른 확인 흐름을 사용할 수 있습니다."
        case .breakingChange:
            return "기존 명령, 설정, 자동화가 그대로 동작하지 않을 수 있습니다."
        case .general:
            return "작은 개선이지만 특정 상황에서는 사용 경험이 달라질 수 있습니다."
        }
    }

    private static func howToUse(for line: String, kind: FriendlyChangeKind) -> [String] {
        let lower = line.lowercased()

        if isSparseReleaseLine(line) {
            return [
                L10n.t("change.sparseRelease.use1"),
                L10n.t("change.sparseRelease.use2"),
                L10n.t("change.sparseRelease.use3")
            ]
        }

        guard L10n.prefersKorean else {
            return [
                L10n.t("how.generic1"),
                L10n.t("how.generic2"),
                L10n.t("how.generic3")
            ]
        }

        if lower.contains("record & replay") || lower.contains("시연한 작업") {
            return [
                "Codex Mac 앱에서 Record & Replay를 사용할 수 있는 계정/지역인지 확인합니다.",
                "반복하려는 화면 작업을 한 번 시연한 뒤 skill로 저장합니다.",
                "다음 작업부터 저장한 skill을 불러와 같은 흐름을 재사용합니다."
            ]
        }

        if lower.contains("자동화 실행 기록") || (lower.contains("automation") && lower.contains("bulk")) {
            return [
                "자동화 실행 기록 화면을 엽니다.",
                "처리할 실행 기록을 확인한 뒤 전체 읽음 처리나 보관 작업을 실행합니다.",
                "남겨둘 실행과 보관할 실행이 구분되는지 확인합니다."
            ]
        }

        if lower.contains("ssh") && (lower.contains("deep link") || lower.contains("연결 관리")) {
            return [
                "원격 작업이나 SSH 관련 링크를 엽니다.",
                "Codex가 SSH 연결 관리 화면으로 바로 이동하는지 확인합니다.",
                "필요한 호스트를 선택해 원격 작업을 이어갑니다."
            ]
        }

        if lower.contains("browser use") && (lower.contains("탭 라우팅") || lower.contains("visible-tab")) {
            return [
                "Browser Use로 웹 작업을 시작합니다.",
                "초안 브라우저 세션이 서버로 이동해도 보던 탭과 주석이 유지되는지 확인합니다.",
                "탭 맥락이 바뀌지 않은 상태에서 디버깅이나 수정 요청을 이어갑니다."
            ]
        }

        if lower.contains("워크스페이스 파일") {
            return [
                "새 스레드나 기존 스레드에서 워크스페이스 파일 브라우저를 엽니다.",
                "필요한 파일을 미리 확인한 뒤 프롬프트에 경로를 연결합니다.",
                "Codex에게 해당 파일 기준으로 수정이나 리뷰를 요청합니다."
            ]
        }

        if lower.contains("디렉터리 선택기") {
            return [
                "새 스레드를 시작할 때 디렉터리 선택기를 엽니다.",
                "작업할 프로젝트 폴더를 직접 선택합니다.",
                "첫 프롬프트를 보내기 전 선택된 워크스페이스가 맞는지 확인합니다."
            ]
        }

        if lower.contains("diff") {
            return [
                "변경 파일 리뷰 화면에서 전체 펼치기 또는 전체 접기를 누릅니다.",
                "먼저 전체 구조를 훑고, 필요한 파일만 다시 펼쳐 세부 Diff를 확인합니다.",
                "리뷰가 끝난 항목은 접어 남은 변경만 보이게 정리합니다."
            ]
        }

        if lower.contains("mcp") && lower.contains("승인") {
            return [
                "MCP 승인 요청이 뜨면 작업 내용과 허용 범위를 확인합니다.",
                "일회성 작업이면 현재 채팅에만 허용합니다.",
                "반복해서 쓰는 신뢰 가능한 도구만 여러 채팅에 걸쳐 허용합니다."
            ]
        }

        if lower.contains("latex") {
            return [
                "수식, 계산식, 기술 문서가 포함된 질문을 Codex에 보냅니다.",
                "메시지와 계획 화면에서 LaTeX가 깨지지 않고 표시되는지 확인합니다.",
                "긴 수식은 원문과 렌더링 결과를 함께 대조합니다."
            ]
        }

        if lower.contains("실행 상태") {
            return [
                "스레드 목록과 현재 작업 행에서 실행 중, 대기 중, 사이드 채팅 상태를 확인합니다.",
                "서브에이전트가 있는 작업은 상위 작업과 하위 상태가 다르게 보이는지 봅니다.",
                "동시에 여러 작업을 돌릴 때 멈춘 작업과 실행 중인 작업을 분리해서 확인합니다."
            ]
        }

        if lower.contains("페어링") || lower.contains("온보딩") {
            return [
                "페어링이 실패하면 표시된 오류 메시지를 먼저 확인합니다.",
                "자동 페어링이 안 되면 수동 페어링 코드를 입력합니다.",
                "연결 뒤에는 원하는 호스트가 선택됐는지 확인합니다."
            ]
        }

        if lower.contains("작업 복구") || lower.contains("재연결") {
            return [
                "네트워크가 바뀐 뒤 작업 목록이 정상 복구되는지 확인합니다.",
                "재연결 표시가 사라진 뒤 같은 스레드에서 이어서 프롬프트를 보냅니다.",
                "호스트별 새로고침이 필요한 경우 해당 호스트만 다시 불러옵니다."
            ]
        }

        if lower.contains("프로필") || lower.contains("설정 화면") {
            return [
                "Codex 프로필 화면에서 공유와 활동 기록 흐름을 확인합니다.",
                "설정 화면에서 자주 쓰는 항목이 예상 위치에 있는지 확인합니다.",
                "변경 뒤에도 계정이나 권한 정보가 과하게 노출되지 않는지 봅니다."
            ]
        }

        if lower.contains("메시지") || lower.contains("transcript") {
            return [
                "긴 대화 스레드를 열어 Assistant 메시지와 Transcript 레이아웃을 확인합니다.",
                "Rate Limit 안내가 뜨면 표시 이름이 이해하기 쉬운지 봅니다.",
                "이전 메시지로 이동하면서 중복 표시나 어색한 줄바꿈이 없는지 확인합니다."
            ]
        }

        if lower.contains("goal") || lower.contains("/goal") {
            return [
                "Codex 입력창에서 `/goal` 또는 Goal 관련 명령을 엽니다.",
                "예: `이 작업을 목표로 잡아줘: 앱 출시 전 보안 점검 완료`처럼 목표를 짧게 씁니다.",
                "완료 기준을 같이 적습니다. 예: `빌드 통과, 테스트 통과, 남은 리스크 정리`.",
                "작업 중에는 Goal 상태를 확인해서 남은 단계와 차단 요인을 봅니다.",
                "완료되면 Goal을 완료 처리해서 다음 작업과 섞이지 않게 합니다."
            ]
        }

        if lower.contains("developer mode") || lower.contains("browser use") {
            return [
                "Codex에서 브라우저 작업을 맡길 때 Developer mode 또는 Browser use를 켭니다.",
                "성능 문제라면 느린 화면, 콘솔 오류, 네트워크 실패가 재현되는 페이지를 열어둡니다.",
                "Codex에게 `브라우저 콘솔과 네트워크까지 확인해서 원인 찾아줘`처럼 요청합니다."
            ]
        }

        if lower.contains("/init") {
            return [
                "프로젝트를 연 뒤 Codex 입력창에 `/init`을 입력합니다.",
                "생성된 프로젝트 지침을 확인하고 팀 규칙이나 빌드 명령을 보강합니다.",
                "다음 작업부터 Codex가 그 지침을 기준으로 동작하는지 확인합니다."
            ]
        }

        if lower.contains("usage-limit") || lower.contains("rate-limit") {
            return [
                "한도 오류가 뜨면 메시지에 표시된 요금제, 워크스페이스, 리셋 시간을 먼저 확인합니다.",
                "작업을 계속해야 하면 리셋 가능 여부나 초대/크레딧 프로그램을 확인합니다.",
                "팀 계정이면 워크스페이스 관리자에게 제한 상태를 공유합니다."
            ]
        }

        if lower.contains("/usage") || lower.contains("usage views") || lower.contains("token activity") {
            return [
                "Codex에서 `/usage`를 열어 오늘, 이번 주, 전체 사용량을 확인합니다.",
                "작업을 많이 맡기기 전 남은 사용량이나 최근 사용 흐름을 먼저 봅니다.",
                "팀이나 유료 계정이면 사용량이 갑자기 늘어난 날이 있는지 확인합니다."
            ]
        }

        if lower.contains("/import") || lower.contains("selectively importing") || lower.contains("claude code") {
            return [
                "Codex에서 `/import`를 실행합니다.",
                "Claude Code에서 가져올 설정, 프로젝트 구성, 최근 채팅 중 필요한 항목만 선택합니다.",
                "가져온 뒤 작은 작업 하나를 실행해 설정이 잘 적용됐는지 확인합니다."
            ]
        }

        if lower.contains("unified mentions menu") || lower.contains("typing `@`") || lower.contains("typing @") {
            return [
                "Codex 입력창에 `@`를 입력합니다.",
                "파일, 플러그인, 스킬 목록에서 필요한 항목을 고릅니다.",
                "예: `@파일명 이 부분 고쳐줘`처럼 바로 작업을 이어갑니다."
            ]
        }

        if lower.contains("scheduled automations") || lower.contains("approval mode") {
            return [
                "예약 자동화 하나를 작은 작업으로 실행해 승인 모드가 의도대로 적용되는지 확인합니다.",
                "수동 승인 모드에서는 작업 전 승인 요청이 뜨는지 봅니다.",
                "자동 실행이 필요한 작업과 승인 필요한 작업을 분리해 둡니다."
            ]
        }

        if lower.contains("search across local conversation history") {
            return [
                "Codex에서 이전 대화나 작업명을 검색합니다.",
                "결과 미리보기를 보고 필요한 대화로 이동합니다.",
                "대소문자가 섞인 검색어도 함께 시도해봅니다."
            ]
        }

        if lower.contains("--profile") || lower.contains("profile") {
            return [
                "터미널에서 `codex --profile <이름>` 형태로 원하는 프로필을 지정합니다.",
                "기존 프로필 설정 오류가 보이면 마이그레이션 안내 링크를 따라 새 형식으로 옮깁니다.",
                "샌드박스나 권한 프롬프트가 예상한 프로필 기준으로 뜨는지 확인합니다."
            ]
        }

        if lower.contains("mcp") || lower.contains("connector") || lower.contains("tool schema") {
            return [
                "사용 중인 MCP 서버나 커넥터를 한 번 다시 연결해봅니다.",
                "OAuth가 필요한 서버는 인증 옵션이 정상적으로 유지되는지 확인합니다.",
                "도구 호출 실패가 줄었는지 작은 작업으로 확인합니다."
            ]
        }

        if lower.contains("reconnect") {
            return [
                "네트워크가 끊긴 뒤 Codex를 다시 연결해봅니다.",
                "이전보다 세션 복구나 재시도 흐름이 안정적인지 확인합니다."
            ]
        }

        if lower.contains("remote") || lower.contains("websocket") || lower.contains("compaction") {
            return [
                "원격 세션을 연결한 뒤 네트워크가 끊겼다가 복구되는 상황을 확인합니다.",
                "이전보다 재시도 메시지나 세션 복구가 자연스러운지 봅니다."
            ]
        }

        if lower.contains("windows") && lower.contains("tui") {
            return [
                "Windows 터미널에서 Codex TUI를 실행합니다.",
                "화면 깨짐이나 글자 잔상이 줄었는지 확인합니다."
            ]
        }

        if lower.contains("sandbox") || lower.contains("permission") {
            return [
                "업데이트 후 평소 쓰던 파일 읽기, 테스트 실행, 네트워크 요청 작업을 한 번 실행합니다.",
                "승인 프롬프트가 새로 뜨면 요청 내용이 맞는지 확인한 뒤 허용합니다.",
                "예전보다 권한 요청이 늘거나 줄었는지 확인합니다."
            ]
        }

        switch kind {
        case .securityFix:
            return ["가능하면 최신 버전으로 업데이트합니다.", "업데이트 후 로그인, 권한, 파일 접근 흐름이 정상인지 확인합니다."]
        case .permissionChange:
            return ["권한 요청이 뜨면 어떤 작업을 허용하는지 확인합니다.", "불필요해 보이는 권한은 거절하고 원문을 확인합니다."]
        case .sandboxChange:
            return ["테스트 실행, 파일 수정, 네트워크 요청처럼 자주 쓰는 작업을 실행해봅니다.", "차단 메시지가 바뀌었는지 확인합니다."]
        case .bugFix:
            return ["이전에 문제를 겪던 상황을 다시 실행해봅니다.", "같은 오류가 재현되는지 확인합니다."]
        case .newFeature:
            return ["릴리즈 원문의 기능 이름을 기준으로 앱/CLI에서 해당 메뉴나 명령을 찾아봅니다.", "작은 테스트 작업으로 먼저 사용해봅니다."]
        case .breakingChange:
            return ["기존 스크립트나 설정을 백업합니다.", "업데이트 후 자동화 명령을 한 번씩 실행해 깨지는 부분이 있는지 확인합니다."]
        case .general:
            return ["업데이트 후 평소 쓰던 흐름을 가볍게 확인합니다."]
        }
    }

    private static func whereToCheck(for line: String, area: String) -> String {
        let lower = line.lowercased()

        if lower.contains("goal") || lower.contains("/goal") {
            return L10n.t("where.goal")
        }
        if lower.contains("워크스페이스 파일") || lower.contains("디렉터리 선택기") {
            return "새 스레드의 워크스페이스 선택 화면과 파일 브라우저"
        }
        if lower.contains("diff") {
            return "Diff 리뷰 화면"
        }
        if lower.contains("mcp") && lower.contains("승인") {
            return "MCP 승인 팝업"
        }
        if lower.contains("latex") {
            return "Codex 메시지와 계획 화면"
        }
        if lower.contains("실행 상태") || lower.contains("서브에이전트") {
            return "스레드 목록, 작업 행, 사이드 채팅, 서브에이전트 상태"
        }
        if lower.contains("페어링") || lower.contains("온보딩") {
            return "페어링과 온보딩 화면"
        }
        if lower.contains("작업 복구") || lower.contains("재연결") {
            return "작업 목록, 재연결 상태, 호스트별 새로고침"
        }
        if lower.contains("프로필") || lower.contains("설정 화면") {
            return "Codex 프로필과 설정 화면"
        }
        if lower.contains("메시지") || lower.contains("transcript") || lower.contains("rate limit") {
            return "대화 Transcript와 메시지 화면"
        }
        if lower.contains("conversation history") || lower.contains("search") {
            return L10n.t("where.search")
        }
        if area == "CLI" {
            return L10n.t("where.cli")
        }
        if area == L10n.t("area.macApp") {
            return L10n.t("where.macApp")
        }
        if area == "IDE" {
            return L10n.t("where.ide")
        }
        if area == L10n.t("area.githubReview") {
            return L10n.t("where.githubReview")
        }
        if area == L10n.t("area.securityPermissions") {
            return L10n.t("where.securityPermissions")
        }
        if area == L10n.t("area.extensionsTools") {
            return L10n.t("where.extensionsTools")
        }
        if area == L10n.t("area.packaging") {
            return L10n.t("where.packaging")
        }
        if area == L10n.t("area.remoteAnalytics") {
            return L10n.t("where.remoteAnalytics")
        }
        return L10n.t("where.originalSources")
    }

    private struct MarkdownSection {
        var title: String
        var lines: [String]
    }

    private static func markdownSections(from body: String) -> [MarkdownSection] {
        var sections: [MarkdownSection] = []
        var currentTitle = L10n.t("section.summary")
        var currentLines: [String] = []

        func flush() {
            let lines = currentLines
            if !lines.isEmpty {
                sections.append(MarkdownSection(title: currentTitle, lines: lines))
            }
            currentLines = []
        }

        for rawLine in body.components(separatedBy: .newlines) {
            let trimmed = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)

            if let heading = markdownHeadingTitle(from: trimmed) {
                flush()
                currentTitle = heading
                continue
            }

            guard let line = meaningfulLine(from: trimmed, dropsSectionIntro: true) else {
                continue
            }
            currentLines.append(line)
        }

        flush()
        return sections
    }

    private static func markdownHeadingTitle(from line: String) -> String? {
        guard line.hasPrefix("#") else {
            return nil
        }

        let title = line
            .drop(while: { $0 == "#" || $0 == " " })
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return title.isEmpty ? nil : title
    }

    private static func displayTitle(forSection title: String) -> String {
        let lower = title.lowercased()

        if containsKorean(title) {
            return title
        }
        if lower.contains("new feature") || lower.contains("feature") {
            return L10n.t("section.newFeatures")
        }
        if lower.contains("bug") || lower.contains("fix") {
            return L10n.t("section.bugFixes")
        }
        if lower.contains("documentation") || lower.contains("docs") {
            return L10n.t("section.documentation")
        }
        if lower.contains("chore") {
            return L10n.t("section.chores")
        }
        if lower.contains("changelog") || lower.contains("changed") {
            return L10n.t("section.changelog")
        }
        if title == L10n.t("section.summary") {
            return title
        }
        return title
    }

    private static func meaningfulLines(from body: String) -> [String] {
        body
            .components(separatedBy: .newlines)
            .compactMap { line in
                meaningfulLine(from: line, dropsSectionIntro: true)
            }
    }

    private static func meaningfulLine(from rawLine: String, dropsSectionIntro: Bool) -> String? {
        let line = rawLine
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "*-#` "))

        let lower = line.lowercased()
        guard !line.isEmpty,
              !lower.hasPrefix("full changelog"),
              !lower.contains("compare/"),
              line.count > 8 else {
            return nil
        }

        if dropsSectionIntro, lower.hasPrefix("what") {
            return nil
        }

        return line
    }

    private static func containsKorean(_ text: String) -> Bool {
        text.range(of: #"[가-힣]"#, options: .regularExpression) != nil
    }

    private static func readableKoreanDetail(from line: String) -> String {
        let cleaned = line
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "*-#` "))

        if let separator = cleaned.range(of: ":") {
            let detail = cleaned[separator.upperBound...]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if !detail.isEmpty {
                return detail
            }
        }

        return cleaned
    }

    private static func containsAny(_ haystack: String, _ needles: [String]) -> Bool {
        needles.contains { haystack.contains($0) }
    }

    private static func isSparseReleaseLine(_ line: String) -> Bool {
        let lower = line.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if lower.range(of: #"^release\s+\d+\.\d+(\.\d+)?([-.][a-z0-9.]+)?$"#, options: .regularExpression) != nil {
            return true
        }
        if lower.range(of: #"^\d+\.\d+(\.\d+)?([-.][a-z0-9.]+)?$"#, options: .regularExpression) != nil {
            return true
        }
        return false
    }
}

public struct DetailedReleaseExplanation: Equatable {
    public var headline: String
    public var plainLanguageSummary: String
    public var userImpactBullets: [String]
    public var attentionBullets: [String]
    public var rawHighlights: [String]
}

public enum DetailedExplanationBuilder {
    public static func explanation(for item: ReleaseItem) -> DetailedReleaseExplanation {
        let highlights = meaningfulLines(from: item.rawBody)
        let primaryCategory = primaryCategoryPhrase(item.categories)
        let headline = L10n.t("detail.headline", item.version, primaryCategory)
        let plainLanguageSummary = plainLanguageSummary(for: item, primaryCategory: primaryCategory, highlights: highlights)

        return DetailedReleaseExplanation(
            headline: headline,
            plainLanguageSummary: plainLanguageSummary,
            userImpactBullets: userImpactBullets(for: item, highlights: highlights),
            attentionBullets: attentionBullets(for: item),
            rawHighlights: Array(highlights.prefix(8))
        )
    }

    private static func plainLanguageSummary(
        for item: ReleaseItem,
        primaryCategory: String,
        highlights: [String]
    ) -> String {
        let firstHighlight = highlights.first ?? item.title
        let impact = item.impactLevel.displayName

        if item.source == .chatGPTReleaseNote, item.categories.contains(.mobileApp) {
            return L10n.t("detail.summary.newFeature", primaryCategory, impact, firstHighlight)
        }

        if item.categories.contains(.security) || item.categories.contains(.permission) {
            return L10n.t("detail.summary.securityPermission", primaryCategory, impact, firstHighlight)
        }

        if item.categories.contains(.breakingChange) {
            return L10n.t("detail.summary.breaking", impact)
        }

        if item.categories.contains(.sandbox) {
            return L10n.t("detail.summary.sandbox", impact, firstHighlight)
        }

        if item.categories.contains(.bugFix) {
            return L10n.t("detail.summary.bugFix", impact, firstHighlight)
        }

        if item.categories.contains(.newFeature) {
            return L10n.t("detail.summary.newFeature", primaryCategory, impact, firstHighlight)
        }

        return L10n.t("detail.summary.general", primaryCategory, impact)
    }

    private static func userImpactBullets(for item: ReleaseItem, highlights: [String]) -> [String] {
        var bullets: [String] = []

        if item.categories.contains(.codexApp) {
            bullets.append(L10n.t("impact.macApp"))
        }
        if item.categories.contains(.codexCLI) {
            bullets.append(L10n.t("impact.cli"))
        }
        if item.categories.contains(.mobileApp) {
            bullets.append(L10n.t("impact.mobileApp"))
        }
        if item.categories.contains(.ide) {
            bullets.append(L10n.t("impact.ide"))
        }
        if item.categories.contains(.githubReview) {
            bullets.append(L10n.t("impact.githubReview"))
        }

        highlights.prefix(3).forEach { highlight in
            bullets.append(L10n.t("impact.highlight", highlight))
        }

        if bullets.isEmpty {
            bullets.append(L10n.t("impact.limited"))
        }

        return bullets
    }

    private static func attentionBullets(for item: ReleaseItem) -> [String] {
        var bullets: [String] = []

        if item.impactLevel >= .high {
            bullets.append(L10n.t("caution.highImpact"))
        }
        if item.categories.contains(.breakingChange) {
            bullets.append(L10n.t("caution.breaking"))
        }
        if item.categories.contains(.permission) || item.categories.contains(.sandbox) {
            bullets.append(L10n.t("caution.permissionSandbox"))
        }
        if item.categories.contains(.security) {
            bullets.append(L10n.t("caution.security"))
        }

        bullets.append(L10n.t("caution.localRules"))
        return bullets
    }

    private static func meaningfulLines(from body: String) -> [String] {
        body
            .components(separatedBy: .newlines)
            .map { line in
                line
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                    .trimmingCharacters(in: CharacterSet(charactersIn: "*-#` "))
            }
            .filter { line in
                !line.isEmpty &&
                    !line.lowercased().hasPrefix("full changelog") &&
                    !line.lowercased().contains("compare/") &&
                    line.count > 8
            }
            .map { String($0.prefix(240)) }
    }

    private static func primaryCategoryPhrase(_ categories: [Category]) -> String {
        if categories.contains(.codexApp) {
            return "Codex Mac App"
        }
        if categories.contains(.codexCLI) {
            return "Codex CLI"
        }
        if categories.contains(.mobileApp) {
            return "ChatGPT iOS"
        }
        if categories.contains(.ide) {
            return "IDE"
        }
        if categories.contains(.githubReview) {
            return "GitHub Review"
        }
        if categories.contains(.sandbox) {
            return "Sandbox"
        }
        return "Codex"
    }
}

import SwiftUI

struct ReleaseCardView: View {
    @ObservedObject var store: ReleaseStore
    let item: ReleaseItem
    let openDetails: () -> Void

    private var digest: FriendlyReleaseDigest {
        FriendlyReleaseDigestBuilder.digest(for: item)
    }

    private var previewChanges: [FriendlyChange] {
        digest.previewChanges(limit: 4)
    }

    private var primaryChange: FriendlyChange? {
        previewChanges.first
    }

    private var supportingBugFix: FriendlyChange? {
        digest.bugFixChanges.first { $0.id != primaryChange?.id }
    }

    private var simpleTitle: String {
        if isSparseRelease {
            return L10n.t("release.simpleTitle.sparse")
        }
        if item.categories.contains(.bugFix), item.categories.contains(.newFeature) {
            return L10n.t("release.simpleTitle.featureAndFix")
        }
        if item.categories.contains(.bugFix) {
            return L10n.t("release.simpleTitle.fix")
        }
        if item.categories.contains(.newFeature) {
            return L10n.t("release.simpleTitle.feature")
        }
        if item.categories.contains(.security) || item.categories.contains(.permission) {
            return L10n.t("release.simpleTitle.security")
        }
        return L10n.t("release.simpleTitle.general")
    }

    private var isSparseRelease: Bool {
        previewChanges.contains { $0.plainDetail == L10n.t("change.sparseRelease.detail") }
    }

    private var metaLine: String {
        L10n.t(
            "release.metaLine",
            ReleaseFormatters.date.string(from: item.publishedAt),
            item.source.displayName,
            item.version
        )
    }

    private var cardTitle: String {
        if item.source == .chatGPTReleaseNote {
            return item.title
        }
        return primaryChange?.userBenefitTitle ?? simpleTitle
    }

    private var secondaryFixText: String? {
        guard let supportingBugFix else {
            return nil
        }
        return "\(supportingBugFix.userBenefitTitle) - \(supportingBugFix.plainDetail)"
    }

    private var usesSectionPreview: Bool {
        item.source == .chatGPTReleaseNote
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text(cardTitle)
                            .font(.title3.weight(.semibold))
                            .lineLimit(2)

                        unreadDot
                    }

                    Text(metaLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)

                    if let primaryChange {
                        HStack(spacing: 6) {
                            ChangePill(text: primaryChange.areaTitle)
                            ChangePill(text: primaryChange.kindTitle)
                        }
                    }
                }

                Spacer()

                ImpactBadge(level: item.impactLevel)
            }

            if usesSectionPreview {
                ReleaseSectionPreview(sections: digest.sections)
            } else if let primaryChange {
                SimpleInfoBlock(
                    icon: "checkmark.circle",
                    title: L10n.t("release.block.benefit"),
                    text: primaryChange.plainDetail
                )

                SimpleInfoBlock(
                    icon: "lightbulb",
                    title: L10n.t("release.block.reason"),
                    text: primaryChange.whyItMatters
                )

                SimpleInfoBlock(
                    icon: "play.circle",
                    title: L10n.t("release.block.useNow"),
                    text: primaryChange.primaryHowToUse
                )
            }

            if let secondaryFixText {
                SimpleInfoBlock(
                    icon: "wrench.and.screwdriver",
                    title: L10n.t("release.block.fixed"),
                    text: secondaryFixText
                )
            }

            HStack(spacing: 10) {
                Button(action: openDetails) {
                    Label(L10n.t("button.simpleDetails"), systemImage: "doc.text.magnifyingglass")
                }

                Button {
                    store.open(item.url)
                } label: {
                    Label(L10n.t("button.original"), systemImage: "arrow.up.right.square")
                }

                Button {
                    item.isRead ? store.markUnread(item) : store.markRead(item)
                } label: {
                    Label(item.isRead ? L10n.t("button.markUnread") : L10n.t("button.markRead"), systemImage: item.isRead ? "circle" : "checkmark.circle")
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
                .stroke(item.isRead ? .clear : Color.blue.opacity(0.35), lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(cardTitle), \(metaLine)")
    }

    @ViewBuilder
    private var unreadDot: some View {
        if !item.isRead {
            Circle()
                .fill(.blue)
                .frame(width: 7, height: 7)
        }
    }
}

private struct ReleaseSectionPreview: View {
    let sections: [FriendlyChangeSection]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(sections.prefix(3)) { section in
                ReleaseSectionPreviewRow(section: section)
            }
        }
    }
}

private struct ReleaseSectionPreviewRow: View {
    let section: FriendlyChangeSection

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: section.systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(section.tint)
                .frame(width: 22, height: 22)
                .background(section.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 6))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 6) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(section.title)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(L10n.t("detail.count", section.changes.count))
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.quaternary.opacity(0.55), in: RoundedRectangle(cornerRadius: 5))

                    Spacer(minLength: 0)
                }

                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(section.changes.prefix(2))) { change in
                        Text(change.plainDetail)
                            .font(.callout)
                            .foregroundStyle(.primary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.32), in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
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

private struct ChangePill: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(.quaternary.opacity(0.65), in: RoundedRectangle(cornerRadius: 6))
    }
}

private struct ImpactBadge: View {
    let level: ImpactLevel

    var body: some View {
        Text(level.simpleDisplayName)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(level.foregroundColor)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(level.tintColor.opacity(0.16), in: RoundedRectangle(cornerRadius: 6))
    }
}

private struct SimpleInfoBlock: View {
    let icon: String
    let title: String
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 9) {
            Image(systemName: icon)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.blue)
                .frame(width: 18, height: 18)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.callout)
                    .foregroundStyle(.primary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private extension ImpactLevel {
    var simpleDisplayName: String {
        switch self {
        case .low:
            L10n.t("release.impact.low")
        case .medium:
            L10n.t("release.impact.medium")
        case .high:
            L10n.t("release.impact.high")
        case .critical:
            L10n.t("release.impact.critical")
        }
    }

    var tintColor: Color {
        switch self {
        case .low:
            .secondary
        case .medium:
            .blue
        case .high:
            .orange
        case .critical:
            .red
        }
    }

    var foregroundColor: Color {
        switch self {
        case .low:
            .secondary
        case .medium:
            .blue
        case .high:
            .orange
        case .critical:
            .red
        }
    }
}

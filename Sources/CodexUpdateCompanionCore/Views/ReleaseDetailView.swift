import SwiftUI

struct ReleaseDetailView: View {
    @ObservedObject var store: ReleaseStore
    let item: ReleaseItem

    private var explanation: DetailedReleaseExplanation {
        DetailedExplanationBuilder.explanation(for: item)
    }

    private var digest: FriendlyReleaseDigest {
        FriendlyReleaseDigestBuilder.digest(for: item)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    explanationSection
                    changeSummarySection
                    allChangesSection
                    securityBugSection
                    impactSection
                    highlightsSection
                    rawNotesSection
                }
                .padding(22)
            }
        }
        .frame(minWidth: 560, minHeight: 520)
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: item.impactLevel == .critical ? "exclamationmark.shield.fill" : "doc.text.magnifyingglass")
                .font(.system(size: 28))
                .foregroundStyle(item.impactLevel == .critical ? .red : .accentColor)

            VStack(alignment: .leading, spacing: 5) {
                Text(explanation.headline)
                    .font(.title2.weight(.semibold))
                    .lineLimit(2)
                Text("\(ReleaseFormatters.date.string(from: item.publishedAt)) · \(item.source.displayName)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Button {
                store.open(item.url)
            } label: {
                Label(L10n.t("button.openOriginal"), systemImage: "arrow.up.right.square")
            }

            Button {
                item.isRead ? store.markUnread(item) : store.markRead(item)
            } label: {
                Label(item.isRead ? L10n.t("button.markUnread") : L10n.t("button.markReadShort"), systemImage: item.isRead ? "circle" : "checkmark.circle")
            }
        }
        .padding(20)
    }

    private var explanationSection: some View {
        DetailSection(title: L10n.t("detail.section.explanation")) {
            Text(explanation.plainLanguageSummary)
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)

            Text(L10n.t("detail.explanation.localRules"))
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private var changeSummarySection: some View {
        DetailSection(title: L10n.t("detail.section.overview")) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(digest.changes.prefix(5).enumerated()), id: \.element.id) { index, change in
                    FriendlyChangeRow(index: index + 1, change: change, showsEvidence: false, showsUsage: true, usageLimit: 2)
                }
            }
        }
    }

    private var allChangesSection: some View {
        DetailSection(title: L10n.t("detail.section.allChanges")) {
            VStack(alignment: .leading, spacing: 16) {
                ForEach(digest.sections) { section in
                    FriendlyChangeSectionView(section: section)
                }
            }
        }
    }

    private var securityBugSection: some View {
        DetailSection(title: L10n.t("detail.section.securityBugs")) {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    Label(L10n.t("detail.securityRelated"), systemImage: "lock.shield")
                        .font(.subheadline.weight(.semibold))

                    if digest.securityRelatedChanges.isEmpty {
                        Text(L10n.t("detail.noSecurity"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(digest.securityRelatedChanges.enumerated()), id: \.element.id) { index, change in
                            FriendlyChangeRow(index: index + 1, change: change, showsEvidence: true, showsUsage: true)
                        }
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Label(L10n.t("detail.bugFixRelated"), systemImage: "wrench.and.screwdriver")
                        .font(.subheadline.weight(.semibold))

                    if digest.bugFixChanges.isEmpty {
                        Text(L10n.t("detail.noBugs"))
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(Array(digest.bugFixChanges.enumerated()), id: \.element.id) { index, change in
                            FriendlyChangeRow(index: index + 1, change: change, showsEvidence: true, showsUsage: true)
                        }
                    }
                }
            }
        }
    }

    private var impactSection: some View {
        DetailSection(title: L10n.t("detail.section.userImpact")) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(explanation.userImpactBullets, id: \.self) { bullet in
                    BulletText(bullet)
                }
            }
        }
    }

    private var highlightsSection: some View {
        DetailSection(title: L10n.t("detail.section.cautions")) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(item.impactLevel.displayName)
                        .font(.caption.weight(.semibold))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))

                    ForEach(item.categories.prefix(5), id: \.self) { category in
                        Label(category.displayName, systemImage: category.systemImage)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }

                ForEach(explanation.attentionBullets, id: \.self) { bullet in
                    BulletText(bullet)
                }
            }
        }
    }

    private var rawNotesSection: some View {
        DetailSection(title: L10n.t("detail.section.rawNotes")) {
            if item.rawBody.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(L10n.t("detail.emptyRawNotes"))
                    .foregroundStyle(.secondary)
            } else {
                Text(item.rawBody)
                    .font(.system(.callout, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}

private struct DetailSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            VStack(alignment: .leading, spacing: 10) {
                content
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct FriendlyChangeRow: View {
    let index: Int
    let change: FriendlyChange
    let showsEvidence: Bool
    var showsUsage = false
    var usageLimit = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Text("\(index)")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 22, height: 22)
                    .background(.blue, in: Circle())

                VStack(alignment: .leading, spacing: 5) {
                    Text(change.userBenefitTitle)
                        .font(.headline)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 6) {
                        DetailChangePill(text: change.areaTitle)
                        DetailChangePill(text: change.kindTitle)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 5) {
                Label(L10n.t("release.block.benefit"), systemImage: "checkmark.circle")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)

                Text(change.plainDetail)
                    .font(.callout)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if showsUsage {
                VStack(alignment: .leading, spacing: 5) {
                    Label(L10n.t("release.block.reason"), systemImage: "lightbulb")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)

                    Text(change.whyItMatters)
                        .font(.callout)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Label(L10n.t("release.block.useNow"), systemImage: "play.circle")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)

                    ForEach(Array(change.howToUse.prefix(usageLimit).enumerated()), id: \.offset) { stepIndex, step in
                        Text("\(stepIndex + 1). \(step)")
                            .font(.callout)
                            .lineSpacing(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Text(L10n.t("detail.whereToCheck", change.whereToCheck))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 3)
                }
                .padding(10)
                .background(.quaternary.opacity(0.45), in: RoundedRectangle(cornerRadius: 8))
            }

            if showsEvidence {
                Text(L10n.t("detail.evidence", change.evidence))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct DetailChangePill: View {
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

private struct FriendlyChangeSectionView: View {
    let section: FriendlyChangeSection

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(section.title)
                    .font(.subheadline.weight(.semibold))

                Text(L10n.t("detail.count", section.changes.count))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 6))

                Spacer()
            }

            if section.title != section.rawTitle {
                Text(section.rawTitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 14) {
                ForEach(Array(section.changes.enumerated()), id: \.element.id) { index, change in
                    FriendlyChangeRow(index: index + 1, change: change, showsEvidence: true, showsUsage: true)
                }
            }
            .padding(12)
            .background(.quaternary.opacity(0.28), in: RoundedRectangle(cornerRadius: 8))
        }
    }
}

private struct BulletText: View {
    let text: String

    init(_ text: String) {
        self.text = text
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "circle.fill")
                .font(.system(size: 5))
                .padding(.top, 7)
                .foregroundStyle(.secondary)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

import Foundation
import XCTest
@testable import CodexUpdateCompanionCore

final class LocalizationFormatTests: XCTestCase {
    func testMacHistoryDetailFormatsCurrentLocaleWithNumericCount() {
        let detail = L10n.t("updates.macHistory.detail", "26.616.32156 (4157)", 5)

        XCTAssertTrue(detail.contains("26.616.32156 (4157)"))
        XCTAssertTrue(detail.contains("5"))
    }

    func testMacHistoryDetailUsesNumericCountSpecifierInEveryLocale() throws {
        let resourcesURL = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .appendingPathComponent("Sources/CodexUpdateCompanionCore/Resources")
        let localeFiles = [
            "en.lproj/Localizable.strings",
            "ja.lproj/Localizable.strings",
            "ko.lproj/Localizable.strings",
            "zh-Hans.lproj/Localizable.strings"
        ]

        for localeFile in localeFiles {
            let fileURL = resourcesURL.appendingPathComponent(localeFile)
            let content = try String(contentsOf: fileURL, encoding: .utf8)
            let line = try XCTUnwrap(
                content
                    .split(separator: "\n")
                    .map(String.init)
                    .first { $0.contains("\"updates.macHistory.detail\"") },
                "Missing updates.macHistory.detail in \(localeFile)"
            )

            XCTAssertTrue(line.contains("%@"), localeFile)
            XCTAssertTrue(line.contains("%d"), localeFile)
            XCTAssertFalse(line.contains("%@개") || line.contains("%@ recent") || line.contains("%@ 件") || line.contains("%@ 个"), localeFile)
        }
    }
}

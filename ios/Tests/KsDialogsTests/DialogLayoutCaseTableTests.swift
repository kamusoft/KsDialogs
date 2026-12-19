#if canImport(UIKit)
import Foundation
import Testing
import UIKit

@testable import KsDialogs

@Suite("レイアウト共通ケース表の全量検証", .serialized)
@MainActor
struct DialogLayoutCaseTableTests {
    @Test("ケース表が読み込めている")
    func caseTableIsLoaded() {
        let table = DialogLayoutCaseLoader.table
        #expect(table.cases.isEmpty == false, "ケース表が空では検証にならない: \(DialogLayoutCaseLoader.caseTableURL.path)")
        #expect(table.tolerance > 0)
    }

    @Test("approvedDiff は書いたフィールドだけを iOS の期待値として上書きする")
    func approvedDiffOverridesOnlyWrittenFields() throws {
        let table = try Self.parseTable(
            approvedDiff: #"{ "ios": { "expected": { "y": 316 }, "reason": "理由", "approvedBy": "承認者" } }"#
        )

        let expected = try #require(table.cases.first).expected
        #expect(expected == DialogLayoutCase.Rect(x: 60, y: 316, w: 280, h: 180))
    }

    @Test(
        "理由か承認の記録が欠けた approvedDiff は表の読み込みを失敗させる",
        arguments: [
            #""approvedBy": "承認者""#,
            #""reason": "理由""#,
            #""reason": "", "approvedBy": "承認者""#,
            #""reason": "理由", "approvedBy": """#,
            #""reason": null, "approvedBy": "承認者""#,
            #""reason": "理由", "approvedBy": null"#,
        ]
    )
    func approvedDiffWithoutRecordFailsLoading(record: String) {
        #expect(throws: DialogLayoutCaseTableError.missingApprovalRecord(caseID: "T01")) {
            try Self.parseTable(approvedDiff: #"{ "ios": { "expected": { "y": 316 }, \#(record) } }"#)
        }
    }

    @Test("Android 向けだけの approvedDiff では共通の期待値のままになる")
    func approvedDiffForOtherPlatformIsIgnored() throws {
        let table = try Self.parseTable(
            approvedDiff: #"{ "android": { "expected": { "y": 316 }, "reason": "理由", "approvedBy": "承認者" } }"#
        )

        let expected = try #require(table.cases.first).expected
        #expect(expected == DialogLayoutCase.Rect(x: 60, y: 320, w: 280, h: 180))
    }

    @Test(
        "レイアウト完了後の実 frame が期待 rect に一致する",
        arguments: DialogLayoutCaseLoader.table.cases
    )
    func actualFrameMatchesExpectedRect(layoutCase: DialogLayoutCase) {
        let contentView = FixedContentSizeView(
            contentSize: CGSize(width: layoutCase.contentSize.w, height: layoutCase.contentSize.h)
        )
        // ケース表の attributes は供給を合成した後の実効値なので、添付だけで与えれば足りる。
        contentView.ksDialogOptions = layoutCase.attributes.options
        contentView.ksDialogPlacement = layoutCase.attributes.placement
        let actual = DialogLayoutMeasurement.measureContentFrame(
            contentView: contentView,
            screen: layoutCase.screen,
            insets: layoutCase.insets,
            pageArea: layoutCase.pageArea
        )

        let tolerance = DialogLayoutCaseLoader.table.tolerance
        let expected = layoutCase.expected
        let detail = "\(layoutCase.id): 期待 (x \(expected.x), y \(expected.y), w \(expected.w), h \(expected.h)) 実測 \(actual)"
        #expect(abs(Double(actual.minX) - expected.x) <= tolerance, "x が一致しない — \(detail)")
        #expect(abs(Double(actual.minY) - expected.y) <= tolerance, "y が一致しない — \(detail)")
        #expect(abs(Double(actual.width) - expected.w) <= tolerance, "w が一致しない — \(detail)")
        #expect(abs(Double(actual.height) - expected.h) <= tolerance, "h が一致しない — \(detail)")
    }

    /// 指定した `approvedDiff` を持つ 1 ケースだけの表を、本物の表と同じ経路で解釈する。
    @discardableResult
    private static func parseTable(approvedDiff: String) throws -> DialogLayoutCaseTable {
        let json = """
        {
          "unit": "pt",
          "tolerance": 1.0,
          "cases": [
            {
              "id": "T01",
              "screen": { "w": 400, "h": 800 },
              "insets": { "top": 50, "bottom": 30, "left": 0, "right": 0 },
              "contentSize": { "w": 280, "h": 180 },
              "attributes": {},
              "expected": { "x": 60, "y": 320, "w": 280, "h": 180 },
              "approvedDiff": \(approvedDiff)
            }
          ]
        }
        """
        return try DialogLayoutCaseLoader.parse(Data(json.utf8))
    }
}
#endif

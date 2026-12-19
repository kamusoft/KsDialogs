/// 共通ケース表の1ケースに置かれた、承認済みの OS 差。
///
/// 期待値を iOS 向けに差し替えてよい唯一の入口 (core/ADR-0009)。iOS の検証に使うエントリだけを読む。
struct DialogLayoutCaseApprovedDiff: Decodable {
    /// 1つの OS 向けのエントリ。
    struct Entry: Decodable {
        /// 差し替える期待値。書かれていないフィールドは共通の期待値のまま残る。
        struct Overrides: Decodable {
            let x: Double?
            let y: Double?
            let w: Double?
            let h: Double?
        }

        let expected: Overrides
        let reason: String?
        let approvedBy: String?
    }

    let ios: Entry?
}

extension DialogLayoutCaseApprovedDiff.Entry {
    /// 共通の期待値に差し替えを反映する。
    ///
    /// 理由か承認の記録が欠けたエントリは期待値の逃げ道になるため、反映せずに失敗させる。
    func applied(to common: DialogLayoutCase.Rect, caseID: String) throws -> DialogLayoutCase.Rect {
        guard let reason, let approvedBy, !reason.isEmpty, !approvedBy.isEmpty else {
            throw DialogLayoutCaseTableError.missingApprovalRecord(caseID: caseID)
        }
        return DialogLayoutCase.Rect(
            x: expected.x ?? common.x,
            y: expected.y ?? common.y,
            w: expected.w ?? common.w,
            h: expected.h ?? common.h
        )
    }
}

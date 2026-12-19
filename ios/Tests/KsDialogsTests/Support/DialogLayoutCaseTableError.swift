/// 共通ケース表の記述が運用の決まりに反しているときの失敗。
enum DialogLayoutCaseTableError: Error, Equatable {
    /// 理由 (`reason`) か承認 (`approvedBy`) の記録がない `approvedDiff` が置かれている。
    case missingApprovalRecord(caseID: String)
}

import Foundation

/// 共通ケース表の1ケース。
/// 「画面サイズ・システム領域の余白・(表示中のページの矩形)・内容サイズ・レイアウト属性 → 期待 rect」の組。
struct DialogLayoutCase: Decodable, Sendable, CustomStringConvertible {
    /// 幅と高さ。
    struct Size: Decodable, Sendable {
        let w: Double
        let h: Double
    }

    /// 4辺の余白。
    struct Insets: Decodable, Sendable {
        let top: Double
        let bottom: Double
        let left: Double
        let right: Double
    }

    /// 期待する矩形 (原点はウィンドウの左上)。
    struct Rect: Decodable, Equatable, Sendable {
        let x: Double
        let y: Double
        let w: Double
        let h: Double
    }

    let id: String
    let screen: Size
    let insets: Insets
    /// 表示中のページの View の矩形 (ウィンドウ座標)。基準領域が表示中のページのケースだけが持つ。
    let pageArea: Rect?
    let contentSize: Size
    let attributes: DialogLayoutCaseAttributes
    /// iOS の期待値。iOS 向けに承認された差があれば、その値で上書きした後の矩形。
    let expected: Rect

    /// 失敗時にどのケースかが分かるよう ID を表示名にする。
    var description: String { id }
}

extension DialogLayoutCase {
    private enum CodingKeys: String, CodingKey {
        case id
        case screen
        case insets
        case pageArea
        case contentSize
        case attributes
        case expected
        case approvedDiff
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        screen = try container.decode(Size.self, forKey: .screen)
        insets = try container.decode(Insets.self, forKey: .insets)
        pageArea = try container.decodeIfPresent(Rect.self, forKey: .pageArea)
        contentSize = try container.decode(Size.self, forKey: .contentSize)
        attributes = try container.decode(DialogLayoutCaseAttributes.self, forKey: .attributes)

        let commonExpected = try container.decode(Rect.self, forKey: .expected)
        let approvedDiff = try container.decodeIfPresent(DialogLayoutCaseApprovedDiff.self, forKey: .approvedDiff)
        expected = try approvedDiff?.ios?.applied(to: commonExpected, caseID: id) ?? commonExpected
    }
}

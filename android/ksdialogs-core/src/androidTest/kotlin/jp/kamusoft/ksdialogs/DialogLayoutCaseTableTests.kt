package jp.kamusoft.ksdialogs

import android.graphics.Color
import androidx.test.ext.junit.rules.ActivityScenarioRule
import androidx.test.ext.junit.runners.AndroidJUnit4
import jp.kamusoft.ksdialogs.support.DialogLayoutCase
import jp.kamusoft.ksdialogs.support.DialogLayoutCaseLoader
import jp.kamusoft.ksdialogs.support.DialogLayoutCaseTable
import jp.kamusoft.ksdialogs.support.DialogLayoutMeasurement
import jp.kamusoft.ksdialogs.support.DialogLayoutTestActivity
import jp.kamusoft.ksdialogs.support.assertMatchesExpectedRect
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith
import org.junit.runners.Parameterized

/**
 * 共通ケース表の全ケースを、実際にレイアウトした View の外形で検証する。
 *
 * ケース表の attributes は供給を合成した後の実効値なので、中身の View への添付だけで与えれば足りる。
 */
@RunWith(Parameterized::class)
class DialogLayoutCaseTableTests(private val layoutCase: DialogLayoutCase) {

    @get:Rule
    val activityRule: ActivityScenarioRule<DialogLayoutTestActivity> =
        ActivityScenarioRule(DialogLayoutTestActivity::class.java)

    @Test
    fun レイアウト完了後の実測外形が期待_rect_に一致する() {
        val actual = DialogLayoutMeasurement.measureDialogRect(
            scenario = activityRule.scenario,
            layoutCase = layoutCase,
            options = layoutCase.attributes.options(),
            attachedPlacement = layoutCase.attributes.placement(),
        )

        assertMatchesExpectedRect(layoutCase, actual)
    }

    @Test
    fun 覆いの色が透明でも同じ外形になる() {
        val actual = DialogLayoutMeasurement.measureDialogRect(
            scenario = activityRule.scenario,
            layoutCase = layoutCase,
            options = layoutCase.attributes.options(overlayColorOverride = Color.TRANSPARENT),
            attachedPlacement = layoutCase.attributes.placement(),
        )

        assertMatchesExpectedRect(layoutCase, actual, note = "覆いの色 = 透明")
    }

    companion object {
        @JvmStatic
        @Parameterized.Parameters(name = "{0}")
        fun cases(): List<DialogLayoutCase> = DialogLayoutCaseLoader.table.cases
    }
}

/**
 * ケース表そのものが検証に足る状態で届いているかと、OS 差の記録 (`approvedDiff`) の解釈を確かめる。
 */
@RunWith(AndroidJUnit4::class)
class DialogLayoutCaseTableLoadingTests {

    @Test
    fun ケース表が読み込めている() {
        val table = DialogLayoutCaseLoader.table

        assertTrue(
            "ケース表が空では検証にならない: ${DialogLayoutCaseLoader.CASE_TABLE_ASSET}",
            table.cases.isNotEmpty(),
        )
        assertTrue("許容誤差が設定されていない", table.tolerance > 0)
    }

    @Test
    fun approvedDiff_は書いたフィールドだけを_Android_の期待値として上書きする() {
        val table = parseTable(
            approvedDiff = """{ "android": { "expected": { "y": 316 }, "reason": "理由", "approvedBy": "承認者" } }""",
        )

        assertEquals(DialogLayoutCase.Rect(x = 60.0, y = 316.0, w = 280.0, h = 180.0), table.cases.single().expected)
    }

    @Test
    fun 理由か承認の記録が欠けた_approvedDiff_は表の読み込みを失敗させる() {
        val incompleteRecords = listOf(
            """"approvedBy": "承認者"""",
            """"reason": "理由"""",
            """"reason": "", "approvedBy": "承認者"""",
            """"reason": "理由", "approvedBy": """"",
            """"reason": null, "approvedBy": "承認者"""",
            """"reason": "理由", "approvedBy": null""",
        )

        incompleteRecords.forEach { record ->
            val failure = assertThrows("記録が欠けているのに読み込めた: $record", AssertionError::class.java) {
                parseTable(approvedDiff = """{ "android": { "expected": { "y": 316 }, $record } }""")
            }
            assertEquals("T01: 理由と承認の記録がない approvedDiff は無効", failure.message)
        }
    }

    @Test
    fun iOS_向けだけの_approvedDiff_では共通の期待値のままになる() {
        val table = parseTable(
            approvedDiff = """{ "ios": { "expected": { "y": 316 }, "reason": "理由", "approvedBy": "承認者" } }""",
        )

        assertEquals(DialogLayoutCase.Rect(x = 60.0, y = 320.0, w = 280.0, h = 180.0), table.cases.single().expected)
    }

    /** 指定した `approvedDiff` を持つ 1 ケースだけの表を、本物の表と同じ経路で解釈する。 */
    private fun parseTable(approvedDiff: String): DialogLayoutCaseTable =
        DialogLayoutCaseLoader.parse(
            """
            {
              "unit": "dp",
              "tolerance": 1.0,
              "cases": [
                {
                  "id": "T01",
                  "screen": { "w": 400, "h": 800 },
                  "insets": { "top": 50, "bottom": 30, "left": 0, "right": 0 },
                  "contentSize": { "w": 280, "h": 180 },
                  "attributes": {},
                  "expected": { "x": 60, "y": 320, "w": 280, "h": 180 },
                  "approvedDiff": $approvedDiff
                }
              ]
            }
            """.trimIndent(),
        )
}

#!/bin/bash
# Sonatype Central Portal Publisher API の操作。deployment の状態照会・release・待機・drop と、
# 座標 + version が Maven Central へ公開済みかの判定を行う。
#
# 使い方:
#   scripts/release/central-portal.sh status <deployment-id>
#   scripts/release/central-portal.sh wait-validated <deployment-id>
#   scripts/release/central-portal.sh release <deployment-id>
#   scripts/release/central-portal.sh wait-published <deployment-id>...
#   scripts/release/central-portal.sh drop <deployment-id>
#   scripts/release/central-portal.sh published <version> [artifactId]
#   scripts/release/central-portal.sh --selftest
#
# サブコマンドの契約:
#
#   status          deployment の状態 (PENDING / VALIDATING / VALIDATED / PUBLISHING /
#                   PUBLISHED / FAILED) を標準出力へ 1 行で出す。その ID の deployment が
#                   存在しない (HTTP 404) 場合は、失敗ではなく `NOT_FOUND` を出す。
#                   削除済みの ID を持ったまま再実行しても、呼び出し側が「引き継ぐ
#                   deployment は無い」と判断して再 upload へ進めるようにするため。
#                   照会そのものが行えなかった (通信失敗・200 と 404 以外の応答・状態を
#                   読めない応答) 場合は失敗する。
#   wait-validated  検証の決着を待つ。PENDING / VALIDATING の間はポーリングを続け、抜けたら
#                   その状態 (VALIDATED / PUBLISHING / PUBLISHED / FAILED / NOT_FOUND) を
#                   status と同じ語彙で標準出力へ 1 行で出す。失敗にするのは上限超過と、
#                   照会そのものが行えなかった場合だけで、
#                   FAILED や NOT_FOUND は失敗ではなく状態として返す。呼び出し側が結果を
#                   コマンド置換で受けて分岐する (upload 直後は VALIDATED 以外を失敗に、
#                   再実行の引き継ぎでは FAILED を drop して upload をやり直す、など) ため、
#                   待機中の進捗行は標準エラーへ出す。
#   release         VALIDATED であることを再確認してから release する。VALIDATED 以外なら
#                   何も送らずに失敗する。状態を確認できなかった場合も同じ。
#                   検証の決着は wait-validated で先に待っておく。
#   wait-published  PUBLISHED になるまで待つ。FAILED / NOT_FOUND になったら失敗する。
#                   deployment ID を複数受け取れる。1 ループで渡された全 ID の状態を照会し、
#                   PUBLISHED になった ID をその場で待機対象から外して残りを待ち続ける
#                   (枠ごとに直列で待つと同期時間が足し算になるため)。すべてが PUBLISHED に
#                   なれば成功、いずれかが FAILED / NOT_FOUND になった時点で失敗し、上限は
#                   全体に対して 1 つ効く。ID が 1 件のときの契約は複数 ID を渡す場合と同じ。
#                   照会そのものが行えなかったときは、同じ ID で続けて 2 回までは待ち続け、
#                   3 回続いたら失敗する (取り消せない release を送った後の待機なので、
#                   Portal の一時的な不調では止めない)。
#                   上限は検証待ちより桁が違う (Central Portal の同期は release の受理から
#                   1 時間級かかる) ため、wait-validated とは別の環境変数を持ち、既定も
#                   長い方 (5400 秒 = 90 分) にしてある。呼び出し側が env で指定し忘れても
#                   短い上限に落ちないようにするため。
#   drop            VALIDATED / FAILED のときだけ削除する。PUBLISHING / PUBLISHED は
#                   API 上削除できないため、理由を出して正常終了する (失敗経路の後始末から
#                   呼ばれるので、削除できない状態を失敗にしない)。NOT_FOUND は既に
#                   存在しないので、同じく何も送らず正常終了する。状態を確認できなかった
#                   場合は、何も送らずに失敗する。
#   published       公開済みなら exit 0、未公開なら exit 1、判定できなければ exit 2。
#                   Publisher API は「座標 + version が公開済みか」を返すエンドポイントを
#                   公開していない (https://central.sonatype.org/publish/publish-portal-api/
#                   が定義するのは upload / status / deployment の release と削除 /
#                   deployment 内ファイルの download のみ) ため、Maven Central の
#                   配信元である repo1.maven.org の pom への HEAD で判定する。
#                   Maven Central への発行は Android 枠 (ksdialogs-core / ksdialogs) と
#                   KMP 枠 (ksdialogs-kmp の全 publication) の 2 つの deployment に分かれる
#                   ため、判定に使う artifactId を第 2 引数で選べる。既定は Android 枠の
#                   代表 `ksdialogs-core` で、KMP 枠は `ksdialogs-kmp` を渡す。枠ごとに
#                   代表を分けないと、片方だけ公開済みの再実行で未公開の枠を skip してしまう。
#
# 認証: Central Portal の User Token を環境変数 MAVEN_CENTRAL_USERNAME /
# MAVEN_CENTRAL_PASSWORD で受け取り、`user:token` を base64 した値を Bearer に載せる。
# published サブコマンドは公開リポジトリを見るだけなので認証を要求しない。
#
# 待機の間隔と上限は環境変数で上書きできる (テストと運用の調整用):
#   KSR_POLL_INTERVAL_SECONDS   wait-validated / wait-published のポーリング間隔 (既定 30)
#   KSR_POLL_TIMEOUT_SECONDS    wait-validated の上限 (既定 1800 = 30 分)
#   KSR_PUBLISHED_TIMEOUT_SECONDS  wait-published の上限 (既定 5400 = 90 分)
#
# ネットワークへ出るのは実行本番だけで、--selftest は HTTP 送信関数をモックへ差し替えて
# URL の組み立て・応答の解釈・状態分岐だけを検査する。

set -euo pipefail

# Publisher API の基点と、Maven Central の配信元。
readonly PORTAL_BASE_URL="https://central.sonatype.com/api/v1/publisher"
readonly MAVEN_CENTRAL_BASE_URL="https://repo1.maven.org/maven2"

# 公開座標。artifactId とディレクトリの対応は groupId のドットをスラッシュに開いたもの。
readonly MAVEN_GROUP_PATH="jp/kamusoft"
# published の既定の判定対象 (Android 枠の代表)。
readonly DEFAULT_MAVEN_ARTIFACT_ID="ksdialogs-core"

usage() {
    cat >&2 <<EOF
使い方: $(basename "${BASH_SOURCE[0]}") <サブコマンド> <引数>

  status <deployment-id>            deployment の状態を出力する
  wait-validated <deployment-id>    検証の決着を待ち、決着した状態を出力する
  release <deployment-id>           VALIDATED を再確認してから release する
  wait-published <deployment-id>... 渡した全 deployment が PUBLISHED になるまで待つ
  drop <deployment-id>              VALIDATED / FAILED のときだけ削除する
  published <version> [artifactId]  公開済みなら 0、未公開なら 1 で終了する
                                    (artifactId の既定は ${DEFAULT_MAVEN_ARTIFACT_ID})
  --selftest                        ネットワークに出ずに自己テストを実行する
EOF
}

fail() {
    echo "::error::$1" >&2
    exit 1
}

# --- URL の組み立て ----------------------------------------------------------------

status_url() {
    echo "${PORTAL_BASE_URL}/status?id=$1"
}

deployment_url() {
    echo "${PORTAL_BASE_URL}/deployment/$1"
}

# Maven Central 上の pom の URL。ここに pom があることが「その version が公開済み」を意味する。
maven_pom_url() {
    local version="$1"
    local artifact_id="${2:-${DEFAULT_MAVEN_ARTIFACT_ID}}"
    echo "${MAVEN_CENTRAL_BASE_URL}/${MAVEN_GROUP_PATH}/${artifact_id}/${version}/${artifact_id}-${version}.pom"
}

# --- HTTP ---------------------------------------------------------------------------

# 認証情報が揃っていなければ、要求を送る前に止める。
#
# この検査を portal_authorization の中に置くと、呼び出しがコマンド置換 (サブシェル) に
# なるため exit がサブシェルしか終わらせず、壊れたヘッダのまま要求が出てしまう。
# 検査は呼び出し側の shell で行う。
require_portal_credentials() {
    if [ -z "${MAVEN_CENTRAL_USERNAME:-}" ] || [ -z "${MAVEN_CENTRAL_PASSWORD:-}" ]; then
        fail "Central Portal の認証情報が無い (MAVEN_CENTRAL_USERNAME / MAVEN_CENTRAL_PASSWORD)"
    fi
}

# Portal API の Authorization ヘッダの値。
portal_authorization() {
    # base64 の改行はヘッダを壊すので落とす (Linux の base64 は既定で 76 桁で折り返す)。
    printf 'Bearer %s' \
        "$(printf '%s:%s' "${MAVEN_CENTRAL_USERNAME}" "${MAVEN_CENTRAL_PASSWORD}" | base64 | tr -d '\n')"
}

# HTTP 要求を 1 件送り、応答を「1 行目 = ステータスコード、2 行目以降 = 本文」の形で
# 標準出力へ出す。引数: <メソッド> <URL> <認証 (auth|noauth)>
#
# 呼び出し側は必ずコマンド置換で受けるため、ステータスコードを変数へ書き出す形にはできない
# (置換はサブシェルで走り、変数が呼び出し側へ戻らない)。応答の先頭行に載せて返す。
# 取り出しは response_status / response_body が行う。
#
# 要求が失敗した (応答が返らなかった) ときは理由を標準エラーへ 1 行出し、非 0 で戻る。
# 注釈 (::error::) にしないのは、公開待ちが吸収する照会もここを通るため。致命と判断した
# 呼び出し側が注釈を出す。
#
# 自己テストはこの関数だけをモックへ差し替える。URL の組み立てと応答の解釈は差し替えの外に
# あるので、モックでも本番と同じ経路が走る。
http_request() {
    local method="$1" url="$2" auth="$3"
    local -a curl_args=(
        --silent --show-error --location
        --connect-timeout 30 --max-time 300
        --request "${method}"
        --write-out $'\n%{http_code}'
    )
    if [ "${method}" = "HEAD" ]; then
        # HEAD は本文を持たない。--head を付けないと curl が本文を待ってしまう。
        curl_args+=(--head --output /dev/null)
    fi
    if [ "${auth}" = "auth" ]; then
        require_portal_credentials
        curl_args+=(--header "Authorization: $(portal_authorization)")
    fi

    local response
    if ! response="$(curl "${curl_args[@]}" "${url}")"; then
        echo "HTTP 要求に失敗した: ${method} ${url}" >&2
        return 1
    fi
    # --write-out で末尾に付けたステータスコードを先頭へ移す。
    printf '%s\n%s' "${response##*$'\n'}" "${response%$'\n'*}"
}

# http_request の応答からステータスコードを取り出す。
response_status() {
    printf '%s' "${1%%$'\n'*}"
}

# http_request の応答から本文を取り出す (本文が無ければ空文字)。
response_body() {
    local response="$1"
    local body="${response#*$'\n'}"
    if [ "${body}" = "${response}" ]; then
        return 0
    fi
    printf '%s' "${body}"
}

# --- 応答の解釈 ----------------------------------------------------------------------

# status 応答の JSON から deploymentState を取り出す。
parse_deployment_state() {
    python3 -c '
import json
import sys

try:
    payload = json.load(sys.stdin)
except ValueError:
    sys.exit(1)
state = payload.get("deploymentState")
if not isinstance(state, str) or not state:
    sys.exit(1)
print(state)
'
}

# deployment が存在しないときに状態の代わりに返す値。API の状態名と衝突しない名前にする。
readonly DEPLOYMENT_NOT_FOUND="NOT_FOUND"

# 照会そのものが行えなかったときに状態の代わりに返す値。これも API の状態名と衝突しない
# 名前にする。
#
# 失敗 (非 0) ではなく状態値で返すのは、致命かどうかが呼び出し側ごとに違うため。呼び出しは
# 必ずコマンド置換になるので、失敗として返すと受け側の動きが errexit の効き方で変わる。
# 素のコマンドとして呼ぶ本番では代入の時点でスクリプトごと終わり、条件式の中で呼ぶ
# 自己テストでは終わらない。状態値なら、どちらの文脈でも同じ分岐を通る。
# 照会の結果を受ける側は、必ずこの値を扱う。既定の分岐へ流すと失敗が正常終了に化ける。
readonly DEPLOYMENT_STATE_UNRESOLVED="UNRESOLVED"

# 公開待ちが失敗にする、同じ deployment を続けて照会できなかった回数。
readonly PUBLISHED_UNRESOLVED_STATE_LIMIT=3

# deployment の状態を照会して 1 行で返す。照会できなかったときは UNRESOLVED を返し、
# 理由を注釈にせず標準エラーへ 1 行出す。
deployment_state() {
    local id="$1"
    local response status state
    if ! response="$(http_request POST "$(status_url "${id}")" auth)"; then
        echo "deployment の状態を照会できない (要求が失敗した): ${id}" >&2
        printf '%s\n' "${DEPLOYMENT_STATE_UNRESOLVED}"
        return 0
    fi
    status="$(response_status "${response}")"
    # 404 は「その ID の deployment はもう無い」であって照会の失敗ではない。drop 済みの
    # ID を引き継いだ再実行がここで止まらないよう、状態として区別できる形で返す。
    if [ "${status}" = "404" ]; then
        printf '%s\n' "${DEPLOYMENT_NOT_FOUND}"
        return 0
    fi
    if [ "${status}" != "200" ]; then
        echo "deployment の状態を照会できない (HTTP ${status}): ${id}" >&2
        printf '%s\n' "${DEPLOYMENT_STATE_UNRESOLVED}"
        return 0
    fi
    if ! state="$(response_body "${response}" | parse_deployment_state)"; then
        echo "状態照会の応答から deploymentState を取り出せない: ${id}" >&2
        printf '%s\n' "${DEPLOYMENT_STATE_UNRESOLVED}"
        return 0
    fi
    printf '%s\n' "${state}"
}

# --- サブコマンド --------------------------------------------------------------------

cmd_status() {
    local id="$1"
    local state
    state="$(deployment_state "${id}")"
    if [ "${state}" = "${DEPLOYMENT_STATE_UNRESOLVED}" ]; then
        fail "deployment の状態を取得できなかった: ${id}"
    fi
    printf '%s\n' "${state}"
}

# 検証の決着を待つ。決着した状態を標準出力へ出し、上限超過と照会できなかった場合を失敗にする。
# 進捗は標準エラーへ出す (呼び出し側は結果をコマンド置換で受けるため)。
cmd_wait_validated() {
    local id="$1"
    local interval="${KSR_POLL_INTERVAL_SECONDS:-30}"
    local timeout="${KSR_POLL_TIMEOUT_SECONDS:-1800}"
    local deadline=$(( SECONDS + timeout ))
    local state

    while :; do
        state="$(deployment_state "${id}")"
        case "${state}" in
            PENDING|VALIDATING)
                ;;
            "${DEPLOYMENT_STATE_UNRESOLVED}")
                fail "検証待ちの deployment の状態を取得できなかった: ${id}"
                ;;
            *)
                printf '%s\n' "${state}"
                return 0
                ;;
        esac
        if [ "${SECONDS}" -ge "${deadline}" ]; then
            fail "検証の決着を待ちきれなかった (上限 ${timeout} 秒、最後の状態 ${state}): ${id}"
        fi
        echo "検証待ち (${state}): ${id}" >&2
        sleep "${interval}"
    done
}

cmd_release() {
    local id="$1"
    local state
    state="$(deployment_state "${id}")"
    if [ "${state}" = "${DEPLOYMENT_STATE_UNRESOLVED}" ]; then
        fail "release の前に deployment の状態を確認できなかった: ${id}"
    fi
    if [ "${state}" != "VALIDATED" ]; then
        fail "release できる状態ではない (VALIDATED を期待、実際は ${state}): ${id}"
    fi

    local status
    status="$(response_status "$(http_request POST "$(deployment_url "${id}")" auth)")"
    # release は本文を返さない。204 以外は受理されていない。
    if [ "${status}" != "204" ]; then
        fail "release に失敗した (HTTP ${status}): ${id}"
    fi
    echo "release を要求した: ${id}"
}

# 渡された全 deployment の公開を待つ。1 ループで全 ID を照会し、PUBLISHED になったものから
# 待機対象を外していく (残りだけを次のループで照会する)。上限は検証待ちと別の変数で持ち、
# 既定を 90 分にしてある (Central の同期の実測が 1 時間級で、検証待ちの 30 分とは桁が違う)。
#
# 照会できなかった回数は ID ごとに数え、状態を取り出せたら 0 に戻す。全 ID で通して数えると、
# 1 巡の間だけ Portal が不調でも枠の数だけ進み、許す長さが枠の数で変わる。
cmd_wait_published() {
    local interval="${KSR_POLL_INTERVAL_SECONDS:-30}"
    local timeout="${KSR_PUBLISHED_TIMEOUT_SECONDS:-5400}"
    local started="${SECONDS}"
    local deadline=$(( started + timeout ))
    local -a pending=("$@")
    # pending と同じ添字で、その ID を続けて照会できなかった回数を持つ
    # (macOS の bash 3.2 には連想配列が無い)。
    local -a unresolved=()
    local -a remaining remaining_unresolved
    local id state states index count

    for id in "${pending[@]}"; do
        unresolved+=(0)
    done

    while :; do
        remaining=()
        remaining_unresolved=()
        states=""
        for index in "${!pending[@]}"; do
            id="${pending[index]}"
            count="${unresolved[index]}"
            state="$(deployment_state "${id}")"
            case "${state}" in
                PUBLISHED)
                    echo "公開された: ${id}"
                    continue
                    ;;
                FAILED)
                    fail "deployment が FAILED になった: ${id}"
                    ;;
                "${DEPLOYMENT_NOT_FOUND}")
                    fail "公開を待っている deployment が存在しない: ${id}"
                    ;;
                "${DEPLOYMENT_STATE_UNRESOLVED}")
                    count=$(( count + 1 ))
                    if [ "${count}" -ge "${PUBLISHED_UNRESOLVED_STATE_LIMIT}" ]; then
                        fail "公開待ちの deployment の状態を ${count} 回続けて取得できなかった (経過 $(( SECONDS - started )) 秒): ${id}"
                    fi
                    # 直前に出ている理由の行が、致命なのか待機を続ける判断なのかを
                    # 実行ログの上で読み分けられるようにする。
                    echo "状態を取得できなかったが待機を続ける (${count} 回目、${PUBLISHED_UNRESOLVED_STATE_LIMIT} 回続いたら失敗): ${id}"
                    ;;
                *)
                    count=0
                    ;;
            esac
            remaining+=("${id}")
            remaining_unresolved+=("${count}")
            states="${states}${states:+, }${id}=${state}"
        done
        if [ "${#remaining[@]}" -eq 0 ]; then
            return 0
        fi
        pending=("${remaining[@]}")
        unresolved=("${remaining_unresolved[@]}")
        if [ "${SECONDS}" -ge "${deadline}" ]; then
            fail "公開を待ちきれなかった (上限 ${timeout} 秒、最後の状態 ${states})"
        fi
        echo "待機中 (${states})"
        sleep "${interval}"
    done
}

cmd_drop() {
    local id="$1"
    local state
    state="$(deployment_state "${id}")"
    case "${state}" in
        VALIDATED|FAILED)
            ;;
        "${DEPLOYMENT_NOT_FOUND}")
            echo "削除しない (deployment が存在しない): ${id}"
            return 0
            ;;
        "${DEPLOYMENT_STATE_UNRESOLVED}")
            fail "drop の前に deployment の状態を確認できなかった: ${id}"
            ;;
        *)
            # PUBLISHING / PUBLISHED は API 上削除できない。PENDING / VALIDATING は
            # 検証中で削除を受け付けないので、いずれも何もせず理由だけ残す。
            echo "削除しない (${state} は削除できる状態ではない): ${id}"
            return 0
            ;;
    esac

    local status
    status="$(response_status "$(http_request DELETE "$(deployment_url "${id}")" auth)")"
    if [ "${status}" != "204" ]; then
        fail "drop に失敗した (HTTP ${status}): ${id}"
    fi
    echo "drop した (${state}): ${id}"
}

cmd_published() {
    local version="$1"
    local artifact_id="${2:-${DEFAULT_MAVEN_ARTIFACT_ID}}"
    local url status
    url="$(maven_pom_url "${version}" "${artifact_id}")"
    status="$(response_status "$(http_request HEAD "${url}" noauth)")"
    case "${status}" in
        200)
            echo "公開済み: ${artifact_id}:${version}"
            return 0
            ;;
        404)
            echo "未公開: ${artifact_id}:${version}"
            return 1
            ;;
        *)
            echo "::error::公開の有無を判定できない (HTTP ${status}): ${url}" >&2
            return 2
            ;;
    esac
}

# --- 自己テスト ----------------------------------------------------------------------
#
# http_request をモックへ差し替え、URL の組み立て・応答の解釈・状態分岐を検査する。
# モックは呼び出しを記録ファイルへ追記し、応答を台本ファイルから 1 件ずつ取り出す。
# 記録とカーソルをファイルに置くのは、失敗を捕まえるためにサブシェルで実行する検査でも
# 呼び出し記録を親から読めるようにするため。

selftest() {
    # trap はスクリプト終了時に走るため、作業ディレクトリの変数は関数ローカルにしない。
    SELFTEST_WORK="$(mktemp -d)"
    trap 'rm -rf "${SELFTEST_WORK}"' EXIT
    local work="${SELFTEST_WORK}"

    MOCK_CALLS="${work}/calls"
    MOCK_SCRIPT="${work}/script"
    MOCK_CURSOR="${work}/cursor"

    local failures=0

    check() {
        local ok="$1" name="$2" detail="${3:-}"
        if [ "${ok}" = "0" ]; then
            echo "  OK   ${name}"
        else
            echo "  NG   ${name}${detail:+ (${detail})}"
            failures=$((failures + 1))
        fi
    }

    # 台本を仕込み直す。各行は "<HTTP ステータス> <本文>" で、呼び出し順に消費される。
    arrange() {
        : > "${MOCK_CALLS}"
        printf '%s\n' "$@" > "${MOCK_SCRIPT}"
        echo 0 > "${MOCK_CURSOR}"
    }

    # 記録された呼び出しを "<メソッド> <URL> <認証>" の行として返す。
    calls() {
        cat "${MOCK_CALLS}"
    }

    # 第 1 引数が第 2 引数を部分文字列として含むなら 0、含まなければ 1 を出力する。
    # (case 文はコマンド置換の中に書けない — パターン末尾の `)` が置換を閉じてしまう)
    contains() {
        if [ "${1#*"$2"}" != "$1" ]; then
            echo 0
        else
            echo 1
        fi
    }

    # 要求の失敗は、http_request をモックへ差し替える前に本物で確かめる。curl だけを
    # 差し替えるので、ネットワークへは出ない。理由の文言まで見るのは、要求の失敗を
    # 受け止めずに素通しすると、空の応答が「HTTP ステータスが 200 でない」の側へ流れて
    # 同じ UNRESOLVED になり、状態値だけでは区別できないため。
    echo "[要求の失敗]"
    local transport_state transport_reason transport_code=0
    transport_state="$(
        curl() { return 28; }
        export MAVEN_CENTRAL_USERNAME="user" MAVEN_CENTRAL_PASSWORD="token"
        deployment_state abc 2> "${work}/transport-reason"
    )" || transport_code=$?
    transport_reason="$(cat "${work}/transport-reason")"
    check "$([ "${transport_code}" = "0" ] && [ "${transport_state}" = "UNRESOLVED" ] && echo 0 || echo 1)" \
        "要求が失敗した照会は UNRESOLVED を状態として返す" "exit ${transport_code} / ${transport_state}"
    check "$(contains "${transport_reason}" "要求が失敗した")" \
        "要求が失敗した照会は応答の解釈へ流さず理由を分ける" "${transport_reason}"
    check "$([ "$(contains "${transport_reason}" "::error::")" = "1" ] && echo 0 || echo 1)" \
        "要求が失敗した理由は注釈にしない" "${transport_reason}"

    # 台本が尽きたときに返すステータス。curl が応答を得られなかったときの値に揃えてあり、
    # 応答を解釈するどの経路でも成功にも既知の状態にも当たらない。
    local MOCK_EXHAUSTED_STATUS="000"

    # http_request のモック。ここから先は本物の curl を呼ばない。
    # 本物と同じく「1 行目 = ステータスコード、2 行目以降 = 本文」の形で返す。
    http_request() {
        local method="$1" url="$2" auth="$3"
        echo "${method} ${url} ${auth}" >> "${MOCK_CALLS}"

        local index
        index="$(cat "${MOCK_CURSOR}")"
        index=$((index + 1))
        echo "${index}" > "${MOCK_CURSOR}"

        local line
        line="$(sed -n "${index}p" "${MOCK_SCRIPT}")"
        if [ -z "${line}" ]; then
            # 台本切れは「応答が返らなかった」ことにして、応答を解釈する側の失敗経路へ流す。
            # 戻り値だけで失敗を伝えると、`if` の条件のように set -e が働かない文脈から
            # 呼ばれたときに呼び出し側へ何も伝わらない。応答として表せば、照会できなかった
            # ことが呼び出し側に届き、待機は照会できない状態が続いたものとして止まる。
            echo "モックの台本が尽きた (${index} 件目): ${method} ${url}" >&2
            printf '%s\n%s' "${MOCK_EXHAUSTED_STATUS}" "mock script exhausted"
            return 0
        fi
        printf '%s\n%s' "${line%% *}" "${line#* }"
    }

    echo "[URL の組み立て]"
    check "$([ "$(status_url abc)" = "https://central.sonatype.com/api/v1/publisher/status?id=abc" ] && echo 0 || echo 1)" \
        "status の URL" "$(status_url abc)"
    check "$([ "$(deployment_url abc)" = "https://central.sonatype.com/api/v1/publisher/deployment/abc" ] && echo 0 || echo 1)" \
        "deployment の URL" "$(deployment_url abc)"
    check "$([ "$(maven_pom_url 1.2.3-beta.4)" = "https://repo1.maven.org/maven2/jp/kamusoft/ksdialogs-core/1.2.3-beta.4/ksdialogs-core-1.2.3-beta.4.pom" ] && echo 0 || echo 1)" \
        "Maven Central の pom の URL (既定は Android 枠)" "$(maven_pom_url 1.2.3-beta.4)"
    check "$([ "$(maven_pom_url 1.2.3-beta.4 ksdialogs-kmp)" = "https://repo1.maven.org/maven2/jp/kamusoft/ksdialogs-kmp/1.2.3-beta.4/ksdialogs-kmp-1.2.3-beta.4.pom" ] && echo 0 || echo 1)" \
        "Maven Central の pom の URL (KMP 枠)" "$(maven_pom_url 1.2.3-beta.4 ksdialogs-kmp)"

    echo "[状態の解釈]"
    arrange '200 {"deploymentId":"abc","deploymentState":"VALIDATED"}'
    check "$([ "$(cmd_status abc)" = "VALIDATED" ] && echo 0 || echo 1)" "status が deploymentState を返す"
    check "$([ "$(calls)" = "POST https://central.sonatype.com/api/v1/publisher/status?id=abc auth" ] && echo 0 || echo 1)" \
        "status は認証つきの POST 1 件" "$(calls)"

    arrange '200 {"deploymentId":"abc"}'
    check "$(if ( cmd_status abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "deploymentState が無い応答で失敗する"

    arrange '401 {"error":"unauthorized"}'
    check "$(if ( cmd_status abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "200 以外の状態照会で失敗する"

    arrange '404 {"error":"not found"}'
    check "$([ "$(cmd_status abc)" = "NOT_FOUND" ] && echo 0 || echo 1)" \
        "404 は NOT_FOUND を返す (失敗にしない)"

    # 照会できなかったことは失敗 (非 0) ではなく状態値で返る。失敗へ戻ると、素のコマンドとして
    # 呼ぶ本番と、条件式の中で呼ぶこの自己テストとで通る分岐が変わる。
    echo "[照会できなかった状態]"
    local unresolved_state unresolved_code unresolved_reason unresolved_response
    for unresolved_response in '503 ' '429 ' '200 {"deploymentId":"abc"}' '200 not-json'; do
        arrange "${unresolved_response}"
        unresolved_code=0
        unresolved_state="$(deployment_state abc 2>/dev/null)" || unresolved_code=$?
        check "$([ "${unresolved_code}" = "0" ] && [ "${unresolved_state}" = "UNRESOLVED" ] && echo 0 || echo 1)" \
            "照会できない応答は UNRESOLVED を状態として返す (${unresolved_response})" "exit ${unresolved_code} / ${unresolved_state}"
        arrange "${unresolved_response}"
        unresolved_reason="$(deployment_state abc 2>&1 >/dev/null)"
        check "$([ -n "${unresolved_reason}" ] && [ "$(contains "${unresolved_reason}" "::error::")" = "1" ] && echo 0 || echo 1)" \
            "照会できない理由は注釈にせず標準エラーへ出す (${unresolved_response})" "${unresolved_reason}"
    done

    # 公開待ち以外は 1 回で失敗する。既定の分岐へ流れて正常終了しないことと、状態を変える
    # 要求を送らないことを、照会の回数と失敗の理由で見る。
    local fatal_subcommand fatal_output fatal_code
    for fatal_subcommand in cmd_status cmd_wait_validated cmd_release cmd_drop; do
        arrange '503 ' '200 {"deploymentState":"VALIDATED"}' '204 '
        fatal_code=0
        fatal_output="$(KSR_POLL_INTERVAL_SECONDS=0 KSR_POLL_TIMEOUT_SECONDS=5 "${fatal_subcommand}" abc 2>&1)" || fatal_code=$?
        check "$([ "${fatal_code}" = "1" ] && [ "$(contains "${fatal_output}" "::error::")" = "0" ] && echo 0 || echo 1)" \
            "${fatal_subcommand} は照会できなければ注釈を出して失敗する" "exit ${fatal_code} / ${fatal_output}"
        check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
            "${fatal_subcommand} は照会できなければ 1 回の照会で止まる" "$(calls)"
    done

    echo "[wait-validated]"
    arrange '200 {"deploymentState":"PENDING"}' '200 {"deploymentState":"VALIDATING"}' '200 {"deploymentState":"VALIDATED"}'
    local waited_state
    waited_state="$(KSR_POLL_INTERVAL_SECONDS=0 cmd_wait_validated abc 2>/dev/null)"
    check "$([ "${waited_state}" = "VALIDATED" ] && echo 0 || echo 1)" \
        "PENDING / VALIDATING を経て VALIDATED を返す" "${waited_state}"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "3" ] && echo 0 || echo 1)" "決着まで照会を繰り返す" "$(calls)"

    for state in FAILED PUBLISHING PUBLISHED; do
        arrange '200 {"deploymentState":"VALIDATING"}' "200 {\"deploymentState\":\"${state}\"}"
        waited_state="$(KSR_POLL_INTERVAL_SECONDS=0 cmd_wait_validated abc 2>/dev/null)" || waited_state="exit $?"
        check "$([ "${waited_state}" = "${state}" ] && echo 0 || echo 1)" \
            "${state} は失敗にせず状態として返す" "${waited_state}"
    done

    arrange '404 {"error":"not found"}'
    waited_state="$(KSR_POLL_INTERVAL_SECONDS=0 cmd_wait_validated abc 2>/dev/null)" || waited_state="exit $?"
    check "$([ "${waited_state}" = "NOT_FOUND" ] && echo 0 || echo 1)" \
        "存在しない deployment は NOT_FOUND を返す (失敗にしない)" "${waited_state}"

    arrange '200 {"deploymentState":"VALIDATING"}' '200 {"deploymentState":"VALIDATING"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_POLL_TIMEOUT_SECONDS=0 cmd_wait_validated abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "上限を過ぎれば失敗する"

    echo "[release]"
    arrange '200 {"deploymentState":"VALIDATED"}' '204 '
    check "$(if ( cmd_release abc > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" "VALIDATED なら release する"
    check "$([ "$(calls | sed -n 2p)" = "POST https://central.sonatype.com/api/v1/publisher/deployment/abc auth" ] && echo 0 || echo 1)" \
        "release は deployment へ POST する" "$(calls | sed -n 2p)"

    arrange '200 {"deploymentState":"PENDING"}'
    check "$(if ( cmd_release abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" "VALIDATED 以外は release しない"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "release しないときは状態照会だけで止まる" "$(calls)"

    arrange '200 {"deploymentState":"VALIDATED"}' '500 '
    check "$(if ( cmd_release abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" "release が 204 以外なら失敗する"

    echo "[drop の状態分岐]"
    local state
    for state in VALIDATED FAILED; do
        arrange "200 {\"deploymentState\":\"${state}\"}" '204 '
        check "$(if ( cmd_drop abc > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" "${state} は drop する"
        check "$([ "$(calls | sed -n 2p)" = "DELETE https://central.sonatype.com/api/v1/publisher/deployment/abc auth" ] && echo 0 || echo 1)" \
            "${state} の drop は DELETE を送る" "$(calls | sed -n 2p)"
    done
    for state in PUBLISHING PUBLISHED PENDING VALIDATING; do
        arrange "200 {\"deploymentState\":\"${state}\"}"
        local output
        output="$(cmd_drop abc 2>&1)"
        check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" "${state} は DELETE を送らない" "$(calls)"
        check "$(contains "${output}" "${state}")" "${state} は理由を出力する" "${output}"
    done

    # drop の後は同じ ID の照会が 404 になる。後始末の直後にもう一度 drop を呼んでも
    # 失敗せず、DELETE も送らないことを確かめる (失敗経路が二重に走っても止まらない)。
    arrange '404 {"error":"not found"}'
    local dropped_output
    dropped_output="$(cmd_drop abc 2>&1)"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "drop 済みの ID には DELETE を送らない" "$(calls)"
    check "$(contains "${dropped_output}" "存在しない")" \
        "drop 済みの ID は存在しない旨を出力する" "${dropped_output}"

    arrange '404 {"error":"not found"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "存在しない deployment の公開待ちは失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "存在しない deployment は 1 回の照会で止まる" "$(calls)"

    arrange '404 {"error":"not found"}'
    check "$(if ( cmd_release abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "存在しない deployment は release しない"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "release しないときは状態照会だけで止まる (NOT_FOUND)" "$(calls)"

    # 待機が止まらなくなる誤りに対しては二層で構えている。内側は `cmd_wait_published` 側で、
    # 照会できない状態が続いたら上限を待たずに止める。外側がここで、公開待ちを回す検査に
    # 期待の成否によらず短い上限を与える (検査は `if` の条件で呼ぶため set -e が働かず、
    # 既定の 90 分のままだと誤りが検査の失敗ではなく自己テストの停止として表れる)。
    # ただし上限に達したことだけでは、上限が効いたのか終端の状態を取りこぼして台本を
    # 使い切ったのかが区別できない。どちらの層も、照会回数の表明と対にして初めて効く。
    echo "[wait-published]"
    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "PUBLISHING を経て PUBLISHED になれば成功する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "3" ] && echo 0 || echo 1)" "PUBLISHED まで照会を繰り返す" "$(calls)"

    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"FAILED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "FAILED になれば失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "2" ] && echo 0 || echo 1)" \
        "FAILED を見つけた時点で止まる (単一 ID)" "$(calls)"

    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHING"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=0 cmd_wait_published abc > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "上限を過ぎれば失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "上限で止まるので 1 巡で終わる" "$(calls)"

    # 公開待ちの上限は検証待ちと別の変数で持つ。検証待ち用の変数を 0 にしても公開待ちは
    # 打ち切られない (両者が同じ変数を見る実装なら、この呼び出しは 1 ループ目で失敗する)。
    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_POLL_TIMEOUT_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "検証待ちの上限は公開待ちに効かない"

    echo "[wait-published の複数 ID]"
    # 2 枠が別々のタイミングで PUBLISHED になっても、遅い方まで待って成功する。
    # 台本 (PUBLISHING, PUBLISHING, PUBLISHED, PUBLISHING, PUBLISHED) に対する照会順は
    # aaa, bbb, aaa, bbb, bbb になる。並行と直列を分ける観測点は 2 件目の照会で、
    # 枠ごとに待ち切る実装なら 2 件目も aaa になる (照会の総数と最後の ID は一致するため、
    # 件数や末尾では両者を分けられない)。
    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHING"}' \
        '200 {"deploymentState":"PUBLISHED"}' '200 {"deploymentState":"PUBLISHING"}' \
        '200 {"deploymentState":"PUBLISHED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "2 件が別々のタイミングで PUBLISHED になれば成功する"
    check "$(contains "$(calls | sed -n 2p)" "id=bbb")" \
        "1 ループで全枠を照会する (直列なら 2 件目も aaa になる)" "$(calls | sed -n 2p)"
    # 3 ループ目の照会は残った枠だけになる。公開済みを外さず毎ループ全件を照会する実装は
    # ここで aaa を照会し直し、台本を使い切って終われない。
    check "$(contains "$(calls | sed -n 5p)" "id=bbb")" \
        "公開済みの枠は次のループで照会しない" "$(calls | sed -n 5p)"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "5" ] && echo 0 || echo 1)" \
        "残った枠だけを照会し続ける" "$(calls)"

    # 片方が FAILED なら、他方が公開済みでも全体を失敗にする
    # (先頭の ID しか見ない実装ならここは成功してしまう)。
    arrange '200 {"deploymentState":"PUBLISHED"}' '200 {"deploymentState":"FAILED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "2 件のうち 1 件が FAILED なら失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "2" ] && echo 0 || echo 1)" \
        "FAILED を見つけた時点で止まる" "$(calls)"

    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHING"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=0 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "2 件とも未公開のまま上限を過ぎれば失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "2" ] && echo 0 || echo 1)" \
        "上限で止まるので 2 件を 1 巡して終わる" "$(calls)"

    # 台本を 1 件伸ばしても、正しい実装の照会数は変わらない。余分まで使い切る実装 (公開済みの
    # 枠を外さない・枠ごとに待ち切る) は、この写しでは台本を先に使い切る。
    arrange '200 {"deploymentState":"PUBLISHING"}' '200 {"deploymentState":"PUBLISHING"}' \
        '200 {"deploymentState":"PUBLISHED"}' '200 {"deploymentState":"PUBLISHING"}' \
        '200 {"deploymentState":"PUBLISHED"}' '200 {"deploymentState":"PUBLISHING"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "台本を 1 件伸ばしても成功する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "5" ] && echo 0 || echo 1)" \
        "台本を 1 件伸ばしても照会は 5 件で終わる" "$(calls)"

    echo "[wait-published の照会できなかった回数]"
    local absorbed_output absorbed_code
    # 続けて 2 回までは吸収する。吸収した実行には注釈を残さず、何回目かを出す。
    arrange '503 ' '429 ' '200 {"deploymentState":"PUBLISHED"}'
    absorbed_code=0
    absorbed_output="$(KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc 2>&1)" || absorbed_code=$?
    check "$([ "${absorbed_code}" = "0" ] && [ "$(contains "${absorbed_output}" "公開された: abc")" = "0" ] && echo 0 || echo 1)" \
        "続けて 2 回照会できなくても待機を続けて成功する" "exit ${absorbed_code} / ${absorbed_output}"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "3" ] && echo 0 || echo 1)" \
        "吸収した後の照会で決着する" "$(calls)"
    check "$([ "$(contains "${absorbed_output}" "待機を続ける (1 回目")" = "0" ] \
        && [ "$(contains "${absorbed_output}" "待機を続ける (2 回目")" = "0" ] && echo 0 || echo 1)" \
        "吸収した照会は何回目かを出す" "${absorbed_output}"
    check "$([ "$(contains "${absorbed_output}" "::error::")" = "1" ] && echo 0 || echo 1)" \
        "吸収した照会は注釈を残さない" "${absorbed_output}"

    # 3 回続いたら失敗する。上限ではなく回数で止まったことを、理由と照会の回数で見る
    # (4 件目を置いてあるので、吸収し続ける実装はここで成功する)。
    arrange '503 ' '503 ' '503 ' '200 {"deploymentState":"PUBLISHED"}'
    absorbed_code=0
    absorbed_output="$(KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc 2>&1)" || absorbed_code=$?
    check "$([ "${absorbed_code}" = "1" ] && [ "$(contains "${absorbed_output}" "::error::公開待ちの deployment の状態を 3 回続けて取得できなかった")" = "0" ] && echo 0 || echo 1)" \
        "3 回続けて照会できなければ注釈を出して失敗する" "exit ${absorbed_code} / ${absorbed_output}"
    check "$([ "$(contains "${absorbed_output}" "(経過 ")" = "0" ] && [ "${absorbed_output%": abc"}" != "${absorbed_output}" ] && echo 0 || echo 1)" \
        "失敗の理由に経過秒数と ID を添える" "${absorbed_output}"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "3" ] && echo 0 || echo 1)" \
        "3 回目の照会で止まる" "$(calls)"

    # 状態を取り出せた照会を挟めば数え直す。
    arrange '503 ' '503 ' '200 {"deploymentState":"PUBLISHING"}' '503 ' '503 ' '200 {"deploymentState":"PUBLISHED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published abc > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "状態を取り出せた照会を挟めば数え直す"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "6" ] && echo 0 || echo 1)" \
        "数え直した後も 2 回まで吸収する" "$(calls)"

    # 回数は ID ごとに数える。2 巡とも両方の枠が照会できないと通算では 4 回になるので、
    # 通して数える実装は 2 巡目で失敗する。
    arrange '503 ' '503 ' '503 ' '503 ' '200 {"deploymentState":"PUBLISHED"}' '200 {"deploymentState":"PUBLISHED"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 0; else echo 1; fi)" \
        "照会できなかった回数は枠ごとに数える"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "6" ] && echo 0 || echo 1)" \
        "2 枠とも 2 回まで吸収する" "$(calls)"

    # 先の枠が公開されて待機対象から外れても、残った枠の回数は引き継ぐ。
    # 照会順は aaa, bbb, aaa, bbb, bbb で、bbb だけが続けて照会できない。
    arrange '200 {"deploymentState":"PUBLISHING"}' '503 ' '200 {"deploymentState":"PUBLISHED"}' '503 ' '503 ' \
        '200 {"deploymentState":"PUBLISHED"}'
    absorbed_code=0
    absorbed_output="$(KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb 2>&1)" || absorbed_code=$?
    check "$([ "${absorbed_code}" = "1" ] && [ "$(contains "${absorbed_output}" "3 回続けて取得できなかった")" = "0" ] \
        && [ "$(calls | wc -l | tr -d ' ')" = "5" ] && echo 0 || echo 1)" \
        "他の枠が公開されても残った枠の回数を引き継ぐ" "exit ${absorbed_code} / $(calls)"

    # 照会できないままでも上限は効く。
    arrange '503 ' '503 '
    absorbed_code=0
    absorbed_output="$(KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=0 cmd_wait_published abc 2>&1)" || absorbed_code=$?
    check "$([ "${absorbed_code}" = "1" ] && [ "$(contains "${absorbed_output}" "公開を待ちきれなかった")" = "0" ] \
        && [ "$(calls | wc -l | tr -d ' ')" = "1" ] && echo 0 || echo 1)" \
        "吸収している間も上限を過ぎれば失敗する" "exit ${absorbed_code} / ${absorbed_output}"

    # 台本が尽きた照会は照会できなかったものとして扱われ、待機は上限を待たずに止まる
    # (内側の層)。短い上限はその外側の保険で、内側が外れたときに停止ではなく失敗として
    # 表れるようにする。照会回数の表明を対にしてあるのは、待機が止まった理由が
    # 「照会できない状態が続いて止まった」のか「上限まで空回りした」のかを分けるため。
    # 照会順は aaa, bbb の繰り返しで、1 件目だけが答えを返すので、bbb が先に 3 回へ達する。
    arrange '200 {"deploymentState":"PUBLISHING"}'
    check "$(if ( KSR_POLL_INTERVAL_SECONDS=0 KSR_PUBLISHED_TIMEOUT_SECONDS=5 cmd_wait_published aaa bbb > /dev/null 2>&1 ); then echo 1; else echo 0; fi)" \
        "台本が尽きても待機が終わらなくなるのではなく失敗する"
    check "$([ "$(calls | wc -l | tr -d ' ')" = "6" ] && echo 0 || echo 1)" \
        "照会できない状態が続けば上限まで空回りせずに止まる" "$(calls)"

    echo "[published]"
    local published_code
    arrange '200 '
    published_code=0
    ( cmd_published 1.2.3 > /dev/null 2>&1 ) || published_code=$?
    check "$([ "${published_code}" = "0" ] && echo 0 || echo 1)" "200 なら公開済み (exit 0)" "exit ${published_code}"
    check "$([ "$(calls)" = "HEAD https://repo1.maven.org/maven2/jp/kamusoft/ksdialogs-core/1.2.3/ksdialogs-core-1.2.3.pom noauth" ] && echo 0 || echo 1)" \
        "published は認証なしの HEAD 1 件 (既定は Android 枠)" "$(calls)"

    arrange '200 '
    published_code=0
    ( cmd_published 1.2.3 ksdialogs-kmp > /dev/null 2>&1 ) || published_code=$?
    check "$([ "${published_code}" = "0" ] && echo 0 || echo 1)" "KMP 枠も 200 なら公開済み" "exit ${published_code}"
    check "$([ "$(calls)" = "HEAD https://repo1.maven.org/maven2/jp/kamusoft/ksdialogs-kmp/1.2.3/ksdialogs-kmp-1.2.3.pom noauth" ] && echo 0 || echo 1)" \
        "artifactId 引数が判定対象の座標を切り替える" "$(calls)"

    arrange '404 '
    published_code=0
    ( cmd_published 1.2.3 > /dev/null 2>&1 ) || published_code=$?
    check "$([ "${published_code}" = "1" ] && echo 0 || echo 1)" "404 なら未公開 (exit 1)" "exit ${published_code}"

    arrange '503 '
    published_code=0
    ( cmd_published 1.2.3 > /dev/null 2>&1 ) || published_code=$?
    check "$([ "${published_code}" = "2" ] && echo 0 || echo 1)" "判定できない応答は exit 2" "exit ${published_code}"

    echo "[認証情報]"
    check "$(if ( MAVEN_CENTRAL_USERNAME="" MAVEN_CENTRAL_PASSWORD="" require_portal_credentials 2>/dev/null ); then echo 1; else echo 0; fi)" \
        "認証情報が空なら止まる"
    check "$(if ( MAVEN_CENTRAL_USERNAME="user" MAVEN_CENTRAL_PASSWORD="" require_portal_credentials 2>/dev/null ); then echo 1; else echo 0; fi)" \
        "片方だけでも止まる"
    check "$(if ( MAVEN_CENTRAL_USERNAME="user" MAVEN_CENTRAL_PASSWORD="token" require_portal_credentials 2>/dev/null ); then echo 0; else echo 1; fi)" \
        "両方あれば通る"
    local authorization
    authorization="$(MAVEN_CENTRAL_USERNAME="user" MAVEN_CENTRAL_PASSWORD="token" portal_authorization)"
    check "$([ "${authorization}" = "Bearer dXNlcjp0b2tlbg==" ] && echo 0 || echo 1)" \
        "Bearer は user:token の base64" "${authorization}"

    if [ "${failures}" -eq 0 ]; then
        echo "失敗なし"
        return 0
    fi
    echo "失敗 ${failures} 件" >&2
    return 1
}

# --- 入口 ----------------------------------------------------------------------------

main() {
    if [ $# -eq 0 ]; then
        usage
        exit 2
    fi

    local subcommand="$1"
    shift

    case "${subcommand}" in
        --selftest)
            selftest
            ;;
        published)
            # 判定に使う artifactId は省略できる (既定は Android 枠の代表)。
            if [ $# -lt 1 ] || [ $# -gt 2 ]; then
                usage
                exit 2
            fi
            # 公開リポジトリを見るだけなので認証を要求しない。
            cmd_published "$@"
            ;;
        wait-published)
            # 複数の deployment をまとめて待てる。
            if [ $# -lt 1 ]; then
                usage
                exit 2
            fi
            require_portal_credentials
            cmd_wait_published "$@"
            ;;
        status|wait-validated|release|drop)
            if [ $# -ne 1 ]; then
                usage
                exit 2
            fi
            # Portal API を叩くサブコマンドは、要求を組み立てる前に認証情報を確かめる。
            require_portal_credentials
            case "${subcommand}" in
                status)         cmd_status "$1" ;;
                wait-validated) cmd_wait_validated "$1" ;;
                release)        cmd_release "$1" ;;
                drop)           cmd_drop "$1" ;;
            esac
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "::error::不明なサブコマンド: ${subcommand}" >&2
            usage
            exit 2
            ;;
    esac
}

main "$@"

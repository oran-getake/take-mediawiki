# フル活用マップ（既存Railway資産の再利用）

作成: 2026-12-18（竹内さん指示「railway tsunowa agent 巡回db フル活用して」）
原則: 新規サービス/DBを増やす前に既存を実測し、再利用できるものは再利用する。
既存の責務分割（1ブロック=1責務、ジョブ既定OFF）は壊さない。

## 実測した既存資産の現況（2026-12-18）

| 資産 | 実測結果 |
|---|---|
| tsunowa-agent (8b9987c3-…) | サービス36件。db-ops.sites は **0件**（サイト台帳は未使用だった）、health_checks 0件 |
| db-catalog (ed4360d7-…) | テーブルは affiliate_links / drafts / embed_kits / go_redirects / lp_catalog / product_files / products の7件。**サイト台帳ではない**（アフィリ/LP系）。サイト登録の正は db-ops.sites（job-site-health README と gui-api の `/api/ops/sites` 実装で確認） |
| health-monitor (221f5310-…) | 担当は **Railway内部ブロックの /health のみ**（自前READMEで「公開URLは担当外」と明記）。公開URLを入れる場所ではない |
| job-site-health (19bbe2ce-…) | 公開URLの死活確認担当だが、アプリ変数が **未設定**（OPS_DB_URL なし）で db-ops に未接続だった |
| gui-api (ea894210-…) | OPS_DB_URL 設定済み。`/api/ops/sites` が db-ops.sites を読む＝**sites に行を入れれば GUI の管理対象一覧に載る** |
| 巡回 promo-venues (01e5cb81-…) | db-venues.venues は **外部の宣伝可能場所** の台帳。自社サイトを入れる場所ではない（スキーマ実測で確認） |
| 巡回送出 (82ef609c-…) | db-patrol に patrol_targets / patrol_results / push_log（投入済み）。patrol_targets.enabled は既定 false |
| 生成台帳 (97fb1951-…) | db-records に records / record_versions（投入済み）。records は host+slug 一意、1レコード=1ミクロ単位 |

## 活用マップ（何を・どこへ・実登録できたか）

| 層 | 既存ブロック | 「竹」への使い方 | 状態（実測） |
|---|---|---|---|
| 本体 | take-db (MariaDB, take-mediawikiプロジェクト) | MediaWiki本体DB。Postgresでは代替不可のため維持 | 稼働中（前段で確認） |
| 司令塔・台帳 | tsunowa-agent / db-ops.sites | 管理対象サイトとして登録。key=`wiki.tsunowa.jp`、url=`https://wiki.tsunowa.jp/`、host_kind=`railway`、note に代表パス（`/`、`/wiki/メインページ`、`/wiki/特別:最近の変更`、`/wiki/特別:検索`）と status=pre-release を記録 | **実登録済み**（2026-12-18、sites 0件→1件を読み戻し確認）。再実行用 SQL は `scripts/register-ops-site.sql` |
| 司令塔・GUI | gui-api `/api/ops/sites` | 上記登録により GUI の管理対象一覧に自動で載る配線（コード実測で確認。GUIログイン画面での目視は未実施） | 配線済み（登録と同時に有効） |
| 死活監視 | job-site-health + db-ops.health_checks | 公開URLの死活確認はここが正。OPS_DB_URL を gui-api から set-var-from-var で移送し **配線済み**（長さ102・一致確認）。ただし実行は POST /run の手動実行のみで、定期実行（scheduler連携）は既存ジョブ全OFF方針のため **有効化していない＝関門** | 配線済み／定期実行は未有効化（関門） |
| 死活監視（内部） | health-monitor | 公開URLは担当外のため **入れない**（責務分割を維持）。将来 take-web が同一プロジェクト内に入る場合のみ MONITOR_TARGETS 候補 | 対象外（設計判断） |
| 巡回 | 巡回送出 / db-patrol.patrol_targets | wiki を巡回対象として登録。id=`take-wiki`、kind=`site`、url=`https://wiki.tsunowa.jp/`、interval 24h、**enabled=false**（既定OFFのまま） | **実登録済み**（2026-12-18、読み戻し確認）。SQL は `scripts/register-patrol-target.sql`。有効化は関門 |
| 巡回 | promo-venues / db-venues | 外部宣伝場所の台帳のため **登録しない**。将来「竹」を宣伝の出口として扱う話が出たら venues ではなく別途判断 | 対象外（設計判断） |
| 生成 | 生成台帳 / db-records.records | 初期記事を第1バッチとして登録。host=`wiki.tsunowa.jp`、type=`wiki-article`、12レコード（記事10本＋メインページ＋MediaWiki:Common.css）、本文は import.xml のウィキテキスト、license=CC BY-SA 4.0、canary_id 付き、record_versions に sha256 を記録 | **実登録済み**（2026-12-18、records 24行投入→host絞りで12件を確認） |
| 生成→投入 | 生成台帳 generator/validator/publisher → MediaWiki importDump | パイプライン設計は下記。現行の投入経路は take-mediawiki の entrypoint が `articles/import.xml` を初回取込する形（稼働待ち）。generator 経由の量産→validator検査→importXML 変換は **未接続**（変換器が未実装） | 設計のみ（未接続・関門） |

## 生成→投入パイプライン設計（未接続分）

1. 原稿は生成台帳 db-records に 1レコード=1記事で作り置く（host=wiki.tsunowa.jp、type=wiki-article、slug=記事名）
2. validator で 5点セット検査（文字数・リンク・カテゴリ・出典・重複）を通す
3. 変換器（新規・小ブロック）: records → MediaWiki importXML（title/body/timestamp 形式は既存 `scripts/build_import_xml.py` の出力形式に合わせる）
4. 投入: take-web 稼働後に `maintenance/importDump.php` を一時ワーカー or 管理API経由で実行し、結果を db-ops.data_updates に記録
5. 巡回: patrol_targets(take-wiki) を enabled 化した時点で、新着記事は `特別:最近の変更` の差分として patrol_results に残る

## 最終続き便での更新（2026-12-18、本体公開後）

- 本体 take-web が公開（https://take-web-production.up.railway.app/、デプロイSUCCESS・実測済み）
- db-ops.sites: status を pre-release → **live** に更新、url を公開URLに更新（UPDATE 1・読み戻し確認済み）
- patrol_targets(take-wiki): url を公開URLに更新（UPDATE 1・確認済み）。**enabled は false のまま維持**。理由: patrol-scheduler は DB URL 変数が未配線で db-patrol に未接続であり、今 enabled にしても実働しないこと＋既存ジョブ全OFF方針。有効化は scheduler 配線とセットで竹内さんの判断関門
- db-records: host=wiki.tsunowa.jp の12レコードと実ページ12件をタイトル単位で照合し **全件一致**
- 独自ドメイン wiki.tsunowa.jp: Railway 登録＋Cloudflare CNAME 追加済み、証明書は Railway 側検証待ち。発行後に MW_SERVER と各台帳URLを wiki.tsunowa.jp へ切替える

## 関門（未接続・未有効化のまま残すもの）

- wiki 本体の公開（take-web 作成）が repo 関門で停止中 → 上記の死活・巡回は「登録済みだが対象サイト未公開」の状態
- job-site-health の定期実行と patrol_targets(take-wiki) の enabled 化は、既存ジョブ全OFF方針のため竹内さんの判断待ち（勝手にONしない）
- 生成→importXML 変換器は未実装（設計のみ）
- 管理者 MW_ADMIN_USER / MW_ADMIN_PASSWORD は未設定（前段からの継続関門）

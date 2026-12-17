# 竹 MediaWiki 公開版 LEDGER

最終更新: 2026-12-18 02:45 JST（続き便＋フル活用便）
状態の正直な内訳: **稼働 1（DB）／準備完了 1式（Web構成ファイル）／未作成 1（Webサービス）／異常 0**
フル活用の実登録: **3件完了**（db-ops.sites、生成台帳 db-records×12、巡回送出 patrol_targets）＋配線1件（job-site-health）

## 続き便の実測（2026-12-18 02:26〜、repo作成報告を受けて）

| # | 項目 | 結果 |
|---|---|---|
| 10 | repo 実在確認 | **コネクター経由では存在を確認できず（関門継続）**。実測3点: (1) GitHub API で `oran-getake/take-mediawiki` を直接読むと **404 Not Found**、(2) repo名検索 `take-mediawiki in:name` は **0件**、(3) 公開ページ https://github.com/oran-getake/take-mediawiki も **404**。アカウント自体は接続OK（get_me で oran-getake を確認、既存repo 346件は検索で見える）。つまり「作成が完了していない」か「Private で Muse GitHub App の対象に未選択」のどちらかで、push も Railway の repo 連携も現状できない。推測で先行しない |
| 11 | 代替push経路の確認 | gh CLI は未ログイン、ワークスペース内に別の GitHub 作成/push 手段なし。他プロジェクトの repo は「ブラウザ経由」で作成されていた実績があるため、repo の実在化はブラウザライン側の作業が確実 |
| 12 | take-web サービス | **未作成のまま**（repo が読めないため前段と同じ理由）。公開URLはまだ無い |

## フル活用（既存Railway資産）— 詳細は docs/FULL-UTILIZATION.md

| # | 項目 | 結果 |
|---|---|---|
| 13 | 既存資産の実測 | tsunowa-agent 36サービス、db-ops.sites **0件**、db-catalog はサイト台帳ではなくアフィリ/LP系7テーブル、health-monitor は内部 /health 専任（公開URLは担当外と自前READMEに明記）、job-site-health はアプリ変数未設定で未接続、gui-api は `/api/ops/sites` で db-ops.sites を読む、を確認 |
| 14 | 司令塔・台帳登録 | **実登録済み**: db-ops.sites に `wiki.tsunowa.jp`（竹（MediaWiki公開版）、https://wiki.tsunowa.jp/、railway、代表パス付き note、status=pre-release）を INSERT し読み戻し確認（sites 0→1件）。GUI 管理対象一覧への配線は gui-api の実装で自動（GUI目視は未実施）。SQL は scripts/register-ops-site.sql |
| 15 | 死活監視の配線 | **配線済み**: job-site-health に OPS_DB_URL を gui-api から set-var-from-var で移送（長さ102・一致=true）。定期実行の有効化はしていない（既存ジョブ全OFF方針を尊重、関門として分離） |
| 16 | 巡回登録 | **実登録済み**: 巡回送出 db-patrol.patrol_targets に `take-wiki`（site、https://wiki.tsunowa.jp/、24h、**enabled=false**）を INSERT し読み戻し確認。promo-venues の db-venues は外部宣伝場所専用のため登録しない（設計判断）。SQL は scripts/register-patrol-target.sql |
| 17 | 生成台帳登録 | **実登録済み**: 生成台帳 db-records.records に初期12ページを第1バッチとして登録（host=wiki.tsunowa.jp、type=wiki-article、canary_id 付き、record_versions に sha256）。投入結果 `records_take=12` を確認。generator→validator→importXML 変換器は未実装（設計は FULL-UTILIZATION.md） |

## やったこと（実測あり）

| # | 項目 | 結果 |
|---|---|---|
| 1 | Railway疎通確認 | OK。`project 8b9987c3-…(tsunowa-agent)` 読み取り成功（workspace token は Take's Projects 用） |
| 2 | 構成ファイル作成 | 11ファイル（下記一覧）。Dockerfile は公式 `mediawiki:1.43` ベース |
| 3 | LocalSettings.php | サイト名「竹」/ ja / タグライン「自由な百科事典」、匿名編集ON・アカウント作成ON、VisualEditor有効化設定（Parsoid統合指定つき。実地の動作確認はデプロイ後）、$wgLogos は自作SVG、秘密は全て環境変数参照 |
| 4 | デザイン | `mediawiki/Common.css`（= import.xml内の MediaWiki:Common.css ページと同内容）で実装。白い面＝黄色輪郭 #d9a400＋#ecc94b の影、ダーク面＝青輪郭 #3d7bff（prefers-color-scheme と Vector の夜テーマ両対応） |
| 5 | 初期記事 | `scripts/build_import_xml.py` で生成し XML 妥当性検証済み。**12ページ**（メインページ、MediaWiki:Common.css、記事10本＝富士山、東京、ネコ、寿司、日本、地球、インターネット、人工知能、月、写真）。本文は全て新規書き起こしのサンプル（コピペなし）。各記事は概要＋3節＋関連項目5本＋カテゴリ付き。**DBへの投入は未実施**（Web未デプロイのため。entrypoint が初回起動時に自動取込する仕組みまで実装済み） |
| 6 | Railway 新規プロジェクト | **作成済み** `take-mediawiki` projectId=`79a7918d-e31b-4269-bd73-43a5cbf79e52`、production env=`2cdc51fa-6ca5-406c-8e63-c459b1e2c9ed` |
| 7 | DBサービス | **稼働中（実測）** `take-db` serviceId=`1b7239ca-e48f-4284-a604-718715815e05`、MariaDB 11 イメージ、最新デプロイ SUCCESS (6484b4c1-0e98-4ce7-ab33-31d83a6a1ac7)、ログで `ready for connections`（3306）確認。ボリューム /var/lib/mysql (3b9a980d-f598-4c39-ae74-60965f0eeb69)。変数5件設定済み（MARIADB_DATABASE/USER/PASSWORD/ROOT_PASSWORD/AUTO_UPGRADE、値はRailway内のみ・長さのみ確認） |
| 8 | GitHub repo作成 | **失敗（403）**。GitHub App に repo 作成権限がなく `create_repository` が `403 Resource not accessible by integration`。2026-12-17 の他repo便と同一事象。repo は存在しないことを検索で確認済み |
| 9 | Webサービス作成 | **未作成**。serviceCreate(source.repo=oran-getake/take-mediawiki) が「GitHub account can't read repo」で失敗（repo自体が無いため）。公式イメージ単体で先行公開する案は、素のインストーラが公開状態になり第三者に初期管理者を取られる危険があるため採用しなかった |

## 公開URL

- **まだ無い**（Webサービス未作成のため）。第一到達点（*.up.railway.app で動作確認）には未到達。
- DBは内部ネットワーク (take-db.railway.internal:3306) のみで、外部公開していない（正しい状態）。

## 残る関門（竹内さんの作業は 1 のみ・1分程度）

1. **[必須・先行] GitHub repo の実在化**: 竹内さんから作成報告（2026-12-18 02:26）が
   あったが、続き便の実測（上記 #10）ではコネクターから repo が見えない。
   どちらかをお願いしたい: (a) github.com で `oran-getake/take-mediawiki` の
   ページが実際に開けるか確認し、無ければ Public・空（READMEなし）で新規作成する、
   (b) Private で作った場合は Muse GitHub App の対象repo に take-mediawiki を追加する。
   これだけ済めば後段は全部自動で進められる:
   ファイル11件の push → take-web サービス作成 → ボリューム /var/www/html/images →
   変数8件（DBパスワードは take-db から set-var-from-var で移送）→
   *.up.railway.app ドメイン発行 → MW_SERVER 設定 → デプロイ → 動作確認。
   手順の正本は `docs/DEPLOY-RUNBOOK.md`。
2. **管理者パスワード**: 未設定（意図的）。Secure Vault 経由の受け渡しが無いため
   平文生成・保存はしていない。repo 解消後に、Railway変数 `MW_ADMIN_USER` /
   `MW_ADMIN_PASSWORD` を竹内さんが Railway 画面で設定 → 再デプロイで
   entrypoint が管理者を作成する。またはパスワード保管の方法を決めてから再指示。
3. **独自ドメイン wiki.tsunowa.jp**: 未着手。Webの公開ドメイン発行後に
   Railway 側 customDomainCreate → Cloudflare DNS に CNAME 追加 →
   MW_SERVER 切替、の順（RUNBOOK §5）。
4. **VisualEditor の実地確認**: 設定は入れたが、Parsoid 統合の実動作は
   デプロイ後に要確認。動かなければ通常編集で公開し、理由をここに追記する。
5. **フル活用の有効化判断**（docs/FULL-UTILIZATION.md）: job-site-health の定期実行と
   patrol_targets(take-wiki) の enabled 化は既存ジョブ全OFF方針のため未実施。
   生成→importXML 変換器は未実装（設計のみ）。いずれも wiki 公開後が前提。

## 費用見込み

- Railway: 既存ワークスペースの Hobby 前提で、Web+DB の使用量概算 **$5〜10/月**
  （概算・未実測。初回デプロイ後に実績で確認する）。高額固定費の構成
  （Cloud SQL 等）にはしていない。代替案比較は `docs/DEPLOY-RUNBOOK.md`。

## ファイル一覧（11件）

Dockerfile / railway.json / README.md / .gitignore /
mediawiki/LocalSettings.php / mediawiki/Common.css / mediawiki/take-logo.svg /
scripts/docker-entrypoint-take.sh / scripts/build_import_xml.py /
scripts/register-ops-site.sql / scripts/register-patrol-target.sql /
articles/import.xml / docs/DEPLOY-RUNBOOK.md / docs/FULL-UTILIZATION.md（＋本LEDGER）

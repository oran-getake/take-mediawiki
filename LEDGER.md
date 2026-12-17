# 竹 MediaWiki 公開版 LEDGER

最終更新: 2026-12-18 03:2x JST（最終続き便）
状態の正直な内訳: **稼働 2（take-db / take-web）／未作成 0／異常 0**
公開URL: **https://take-web-production.up.railway.app/** （稼働中・実測済み）
フル活用の後段: **db-ops.sites を live に更新済み／巡回はURL更新のみで有効化は関門／生成台帳12件と実ページ12件が完全一致**

## 最終続き便の実測（2026-12-18 02:40〜）

| # | 項目 | 結果 |
|---|---|---|
| 18 | repo push | **完了**。空repo（409 Git Repository is empty を実測）へ構成ファイル15件を初回push（commit ed779f4f）。読み戻し照合済み（list_commits / get_file_contents で一致）。以降の修正8件も全てpush＋照合済み（〜8c8b04bf） |
| 19 | take-web サービス作成 | **完了** serviceId=21d80160-ef1e-47a7-97fe-9e29e9c7af15、repo連携（oran-getake/take-mediawiki, main）、ボリューム /var/www/html/images（73103afe-…） |
| 20 | 変数移送 | **完了**。MW_DB_PASSWORD は take-db の MARIADB_PASSWORD から set-var-from-var（長さ48・match=true、平文は一切出していない）。MW_DB_HOST/PORT/NAME/USER、MW_SECRET_KEY(64hex)/MW_UPGRADE_KEY(16hex) は生成してRailway変数にのみ設定。MW_SERVER は公開ドメイン発行後に設定 |
| 21 | 公開ドメイン | **発行済み** take-web-production.up.railway.app（serviceDomain id 84197877-…） |
| 22 | デプロイ | **SUCCESS**（最新 deployment 12f25b1b-…）。途中で4件の実障害を修正（下記「直した障害」） |
| 23 | トップ表示 | **OK**。`/` → 301 → /wiki/メインページ 200、サイト名「竹」・タグライン「自由な百科事典」・Vector 2022 表示を確認 |
| 24 | 初期記事 | **OK**。API allpages で11件（記事10本＝富士山、東京、ネコ、寿司、日本、地球、インターネット、人工知能、月、写真＋メインページ）＋MediaWiki:Common.css の計12ページを確認。各記事ページは個別に HTTP 200・本文あり・「存在しません」表示なし |
| 25 | 検索 | **OK**。特別:検索（富士山）で 200・結果表示（ヒット25箇所） |
| 26 | Common.css 反映 | **OK**。当初は import.xml の content model が wikitext で site.styles が空（0バイト）だったため、モデルを css に修正して再取込。現在 load.php の site.styles は 852バイトで #d9a400 / #ecc94b / #3d7bff を含むことを実測 |
| 27 | 匿名編集 | **OK**。未ログインで /wiki/富士山?action=edit が 200・編集フォーム（wpTextbox1）表示を確認 |
| 28 | 最近の更新 | **OK**。当初は種記事のタイムスタンプが未来（2026-12-18T00:00Z）で recentchanges が空だったため、過去（2026-12-17T00:00Z）に直して再取込。API recentchanges に12件、特別:最近の更新ページも 200 で表示 |
| 29 | VisualEditor | **利用可（API実測）**。api.php?action=visualeditor&paction=metadata が result=success を返し、Parsoid統合の動作を確認。ブラウザ上のGUI編集の目視までは未実施 |
| 30 | db-ops.sites 後段 | **更新済み**。status pre-release → **live**、url → https://take-web-production.up.railway.app/ に更新し読み戻し確認（UPDATE 1）。作業用一時ワーカー（take-temp-sql）は削除済み |
| 31 | 巡回 patrol_targets | **URL更新のみ・有効化はしない判断**。take-wiki の url を公開URLに更新（UPDATE 1、読み戻し確認）。enabled は false のまま。理由: 巡回送出の patrol-scheduler は DB URL 変数が未配線で db-patrol に接続されておらず、今 enabled にしても巡回は実働しない。加えて既存ジョブ全OFF方針のため、有効化は竹内さんの判断関門として残す |
| 32 | 生成台帳 db-records 照合 | **完全一致**。host=wiki.tsunowa.jp の12レコード（slug一覧）を読み出し、実ページ12件とタイトル単位で全件一致を確認 |
| 33 | 独自ドメイン wiki.tsunowa.jp | **接続済み・証明書検証待ち**。Railway customDomainCreate 完了（id c7e004b9-…）、要求CNAME `wiki → d7fmb7b7.up.railway.app` を Cloudflare DNS（tsunowa.jp ゾーン）に DNS-only で追加済み（record de015496-…）。DNSレコードは Railway 側で DNS_RECORD_STATUS_PROPAGATED まで進んだが、証明書は CERTIFICATE_STATUS_TYPE_VALIDATING_OWNERSHIP のまま＝発行待ち。証明書発行を確認してから MW_SERVER を https://wiki.tsunowa.jp に切替える（RUNBOOK §5 の順序どおり、未切替） |

## 直した障害（全て実測→修正→再デプロイで解消）

1. **update.php が空DBで死ぬ**: MW 1.43 は LocalSettings 既存だと update.php の設定検証が `page` テーブル不在で DBQueryError 1146。entrypoint に「空DBなら maintenance/tables-generated.sql を先に適用」を追加
2. **$wgSpamRegex の型**: 1.43 では配列必須。文字列→配列に修正（これが障害1の検証エラーの正体だった）
3. **Apache AH00534 (More than one MPM loaded)**: 公式イメージに mpm_event と mpm_prefork が両方有効だった。Dockerfile の a2dismod が効かなかったため、entrypoint 起動時に mods-enabled を実測ログ＋event/worker の symlink 除去で確定させる runtime guard を追加
4. **Vector スキンが無効**: 1.43 では wfLoadSkin('Vector') の明示が必要。LocalSettings に追加
5. **Common.css の content model** と **種タイムスタンプ未来問題**: 上記 #26 / #28

## 残る関門

1. **管理者作成（要・竹内さん作業）**: MW_ADMIN_USER / MW_ADMIN_PASSWORD は未設定のまま（平文生成・保存はしていない）。Railway の take-web 変数に両方を設定 → 再デプロイで entrypoint が createAndPromote を自動実行する。
   - 管理者が居ない状態で公開できる範囲: 閲覧・匿名編集・アカウント作成は全て可能（サイトの目的どおり）。ただし荒らし・スパム投稿への対処（削除/ブロック/保護）は管理者が居ないとできない。
   - 判断（RUNBOOK準拠）: **匿名編集ONのまま公開を継続する**。理由は「誰でも気軽に投稿編集」がこのサイトの目的そのものであること。緩和策は設定済み（編集レート制限 20回/60秒/IP、SpamRegex の初期リスト）。ただし管理者不在が長引くと荒らし対処ができないため、管理者作成は最優先の残関門とする。
2. **独自ドメインの証明書**: Railway 側の検証完了待ち（DNS は設定済み）。完了後に MW_SERVER 切替＋再デプロイで wiki.tsunowa.jp が正規URLになる。db-ops.sites / patrol_targets の URL もその時点で wiki.tsunowa.jp 表記へ戻す。
3. **巡回の有効化判断**: patrol-scheduler の DB 配線とセットで竹内さん判断（#31）。
4. **生成→importXML 変換器**: 未実装（設計のみ、docs/FULL-UTILIZATION.md）。現行の投入経路は entrypoint の import.xml 初回取込。

## 費用見込み

- Railway: Web+DB の使用量概算 **$5〜10/月**（概算・未実測。初回請求で確認）。高額固定費の構成にはしていない。

## ファイル一覧（repo: oran-getake/take-mediawiki, main）

Dockerfile / railway.json / README.md / .gitignore / LEDGER.md /
mediawiki/LocalSettings.php / mediawiki/Common.css / mediawiki/take-logo.svg /
scripts/docker-entrypoint-take.sh / scripts/build_import_xml.py /
scripts/register-ops-site.sql / scripts/register-patrol-target.sql /
articles/import.xml / docs/DEPLOY-RUNBOOK.md / docs/FULL-UTILIZATION.md /
tools/ops-sql-worker/Dockerfile / tools/ops-sql-worker/run.sh

## 前段までの記録（要約）

- Railway project take-mediawiki（79a7918d-…）作成、take-db（MariaDB 11, serviceId 1b7239ca-…）稼働、ボリューム /var/lib/mysql。DBは内部ネットワークのみで外部公開なし。
- フル活用の実登録（前段）: db-ops.sites 登録（0→1件）、job-site-health へ OPS_DB_URL 配線（定期実行は未有効化）、patrol_targets 登録（enabled=false）、db-records へ初期12ページ登録。詳細は docs/FULL-UTILIZATION.md。

# デプロイ手順書（関門の先）

前提: GitHub repo `oran-getake/take-mediawiki` が作成済みで、本フォルダの
ファイルが push 済みであること。

1. Railway プロジェクト `take-mediawiki` は作成済み
   - projectId: 79a7918d-e31b-4269-bd73-43a5cbf79e52
   - environment (production): 2cdc51fa-6ca5-406c-8e63-c459b1e2c9ed
   - DBサービス `take-db` (1b7239ca-e48f-4284-a604-718715815e05) は
     MariaDB 11 イメージで稼働中、ボリューム /var/lib/mysql 付き、
     変数設定済み（値はRailway内のみ）
2. Webサービス作成（repo が読めるようになった後にAPIで実行）:
   - serviceCreate: name=take-web, source.repo=oran-getake/take-mediawiki, branch=main
   - volumeCreate: mountPath=/var/www/html/images
   - 変数: MW_DB_HOST=take-db.railway.internal, MW_DB_PORT=3306,
     MW_DB_NAME=takewiki, MW_DB_USER=takewiki,
     MW_DB_PASSWORD=<take-db の MARIADB_PASSWORD と同値（set-var-from-var で移送）>,
     MW_SECRET_KEY=<ランダム64hex>, MW_UPGRADE_KEY=<ランダム16hex>, PORT=80
   - serviceDomainCreate で *.up.railway.app を発行し、
     MW_SERVER=https://<発行ドメイン> を設定して再デプロイ
3. 動作確認: トップ（/wiki/メインページ）、記事10本、検索、
   匿名編集の保存、特別:最近の変更、MediaWiki:Common.css の反映
4. 管理者作成（関門）: Railway変数 MW_ADMIN_USER と MW_ADMIN_PASSWORD を
   竹内さんが設定（パスワードはチャットに出さない）→ 再デプロイで
   entrypoint が createAndPromote を実行する
5. 独自ドメイン wiki.tsunowa.jp（任意・後段）:
   Railway で customDomainCreate(wiki.tsunowa.jp) → 表示されるCNAME先を
   Cloudflare DNS (tsunowa.jp ゾーン) に追加 → 証明書発行を確認 →
   MW_SERVER を https://wiki.tsunowa.jp に変更して再デプロイ

## 代替案比較（Railwayが成立しなかった場合用に事前評価）

| 案 | 構成 | 月額見込み（概算） | 備考 |
|---|---|---|---|
| Railway（採用） | Web 1 + MariaDB 1 + Volume 2 | Hobby $5 込みで概ね $5〜10 | 既存運用と同基盤、変数・ドメイン発行がAPIで完結 |
| Cloud Run + Cloud SQL | Cloud Run (min0) + Cloud SQL MySQL 最小 | Cloud SQL の固定費が中心で概ね ¥1,500〜3,000+ | 固定費が常時発生。GCSにアップロード置き場も別途必要 |
| VPS | さくら/KAGOYA等 + Docker Compose | ¥800〜2,000程度 | 安いが更新・証明書・バックアップを全部自前運用 |

※金額は2026-12時点の概算で実測ではない。実請求は初回デプロイ後に確認する。

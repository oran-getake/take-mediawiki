# 竹 (Take) — MediaWiki 公開版

誰でも気軽に投稿・編集・閲覧できる、自由な百科事典を目指すWiki。
Wikipedia風の汎用百科「竹」の、静的クローンではない本物の投稿型版。

- エンジン: MediaWiki 1.43 LTS（公式Dockerイメージ、VisualEditor同梱）
- サイト名: 竹 / 言語: 日本語 (ja) / タグライン: 自由な百科事典
- 匿名編集ON、アカウント作成ON
- デザイン: 白い面は黄色輪郭 (#d9a400 / #ecc94b)、黒い面は青色輪郭 (#3d7bff)
  （`MediaWiki:Common.css` で実装。ロゴは本repoの自作SVG、商標流用なし）
- ライセンス: 投稿は CC BY-SA 4.0

## 構成

| ファイル | 役割 |
|---|---|
| `Dockerfile` | mediawiki:1.43 ベース、設定と初期記事を取り込み |
| `mediawiki/LocalSettings.php` | 環境変数駆動の設定（秘密情報は含まない） |
| `mediawiki/Common.css` | デザイン正本（import.xml内の同名ページと同内容） |
| `mediawiki/take-logo.svg` | 自作ロゴ |
| `scripts/docker-entrypoint-take.sh` | DB待ち→スキーマ作成/更新→管理者作成（変数がある場合）→初期記事の初回のみ取込 |
| `scripts/build_import_xml.py` | 初期記事XMLの生成（本文は全て新規書き起こし） |
| `articles/import.xml` | 初期12ページ（記事10本＋メインページ＋Common.css） |

## 必要な環境変数（Railway Variables にだけ置く）

`MW_SERVER`（公開オリジン）, `MW_DB_HOST`, `MW_DB_PORT`, `MW_DB_NAME`,
`MW_DB_USER`, `MW_DB_PASSWORD`, `MW_SECRET_KEY`, `MW_UPGRADE_KEY`,
任意: `MW_ADMIN_USER`, `MW_ADMIN_PASSWORD`（管理者を作成する場合のみ）

DBサービス (MariaDB) 側: `MARIADB_DATABASE`, `MARIADB_USER`,
`MARIADB_PASSWORD`, `MARIADB_ROOT_PASSWORD`

## デプロイ手順

`docs/DEPLOY-RUNBOOK.md` と `LEDGER.md` を参照。

INSERT INTO sites (key, name, url, host_kind, note, updated_at) VALUES (
  'wiki.tsunowa.jp',
  '竹（MediaWiki公開版）',
  'https://wiki.tsunowa.jp/',
  'railway',
  '{"paths":["/","/wiki/メインページ","/wiki/特別:最近の変更","/wiki/特別:検索"],"status":"pre-release","railway_project":"take-mediawiki","repo":"oran-getake/take-mediawiki","note":"公開URL未発行のため死活チェック未稼働。発行後にjob-site-healthを手動/runで確認する"}',
  now()
) ON CONFLICT (key) DO UPDATE SET name=EXCLUDED.name, url=EXCLUDED.url, host_kind=EXCLUDED.host_kind, note=EXCLUDED.note, updated_at=now();
SELECT 'sites_now=' || count(*) FROM sites;
SELECT 'site_row|' || key || '|' || url || '|' || host_kind FROM sites WHERE key='wiki.tsunowa.jp';

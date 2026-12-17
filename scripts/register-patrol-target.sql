INSERT INTO patrol_targets (id, kind, url, interval_hours, enabled) VALUES (
  'take-wiki', 'site', 'https://wiki.tsunowa.jp/', 24, false
) ON CONFLICT (id) DO UPDATE SET url=EXCLUDED.url, interval_hours=EXCLUDED.interval_hours;
SELECT 'target|' || id || '|' || kind || '|' || url || '|enabled=' || enabled FROM patrol_targets WHERE id='take-wiki';

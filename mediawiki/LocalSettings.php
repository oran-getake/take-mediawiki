<?php
# 竹 (Take) — LocalSettings.php
# All secrets / host-specific values come from environment variables
# (Railway Variables). Nothing secret is written in this file.
if ( !defined( 'MEDIAWIKI' ) ) { exit; }

function take_env( $name, $default = '' ) {
    $v = getenv( $name );
    return ( $v === false || $v === '' ) ? $default : $v;
}

## Site identity
$wgSitename = "竹";
$wgMetaNamespace = "竹";
$wgLanguageCode = "ja";
$wgLocaltimezone = "Asia/Tokyo";
date_default_timezone_set( $wgLocaltimezone );

## Server / URLs — MW_SERVER must be set to the public origin
## (e.g. https://take-mediawiki-production-xxxx.up.railway.app or
##  https://wiki.tsunowa.jp). Falls back to a relative-ish default.
$wgServer = take_env( 'MW_SERVER', 'http://localhost' );
$wgScriptPath = "";
$wgResourceBasePath = $wgScriptPath;
$wgArticlePath = "/wiki/$1";
$wgUsePathInfo = true;

## Logo (original mark shipped in this repo; no Wikipedia trademark use)
$wgLogos = [
    '1x' => "$wgResourceBasePath/take-logo.svg",
    'icon' => "$wgResourceBasePath/take-logo.svg",
    'wordmark' => null,
    'tagline' => [
        'text' => "自由な百科事典",
        'width' => 118,
        'height' => 14,
    ],
];
$wgFavicon = "$wgResourceBasePath/take-logo.svg";

## Database (MariaDB service on Railway, referenced by variables)
$wgDBtype = "mysql";
$wgDBserver = take_env( 'MW_DB_HOST', 'db' );
$wgDBport = (int)take_env( 'MW_DB_PORT', '3306' );
$wgDBname = take_env( 'MW_DB_NAME', 'takewiki' );
$wgDBuser = take_env( 'MW_DB_USER', 'takewiki' );
$wgDBpassword = take_env( 'MW_DB_PASSWORD' );   # Railway variable only
$wgDBprefix = "";
$wgDBTableOptions = "ENGINE=InnoDB, DEFAULT CHARSET=binary";
$wgSQLMode = "";

## Secret keys — must be set as Railway variables (generate once, keep there)
$wgSecretKey = take_env( 'MW_SECRET_KEY' );
$wgUpgradeKey = take_env( 'MW_UPGRADE_KEY' );

## Uploads (stored on the persistent volume mounted at images/)
$wgEnableUploads = true;
$wgUploadDirectory = "$IP/images";
$wgUploadPath = "$wgScriptPath/images";
$wgUseImageMagick = true;
$wgImageMagickConvertCommand = "/usr/bin/convert";
$wgFileExtensions = [ 'png', 'gif', 'jpg', 'jpeg', 'webp', 'svg' ];

## Open editing — the point of this site:
## anyone can read, create an account, and edit, including anonymously.
$wgGroupPermissions['*']['read'] = true;
$wgGroupPermissions['*']['edit'] = true;
$wgGroupPermissions['*']['createpage'] = true;
$wgGroupPermissions['*']['createtalk'] = true;
$wgGroupPermissions['*']['createaccount'] = true;
$wgGroupPermissions['user']['edit'] = true;

## Light anti-spam for an open wiki (no login wall)
$wgRateLimits['edit']['*'] = [ 20, 60 ];          // 20 edits / 60s per IP
$wgRateLimits['edit']['user'] = [ 60, 60 ];
$wgSpamRegex = [ "/(casino|viagra|cialis)/i" ];  // starter list, tune later (array required in MW 1.43)

## Skin: Vector 2022 (default in 1.43). Design colours are applied through
## MediaWiki:Common.css (see articles/import.xml) so admins can tune live:
## white surfaces get a yellow outline (#d9a400 / #ecc94b),
## dark surfaces get a blue outline (#3d7bff).
wfLoadSkin( 'Vector' );
$wgDefaultSkin = "vector-2022";

## VisualEditor (bundled with MediaWiki 1.43; Parsoid is integrated in PHP)
wfLoadExtension( 'VisualEditor' );
$wgDefaultUserOptions['visualeditor-editor'] = "visualeditor";
$wgVisualEditorAvailableNamespaces = [ NS_MAIN => true, NS_USER => true ];
$wgVirtualRestConfig['modules']['parsoid'] = [
    'url' => 'http://localhost' . $wgScriptPath . '/rest.php',
    'domain' => 'localhost',
];

## Search / misc
$wgEnableEmail = false;               // no mail server configured yet
$wgEnotifUserTalk = false;
$wgMainCacheType = CACHE_ACCEL;
$wgCacheDirectory = "$IP/cache";
$wgJobRunRate = 1;
$wgPingback = false;
$wgRightsPage = "";
$wgRightsText = "CC BY-SA 4.0";
$wgRightsUrl = "https://creativecommons.org/licenses/by-sa/4.0/deed.ja";

## Debug off for production
$wgShowExceptionDetails = false;
$wgDevelopmentWarnings = false;

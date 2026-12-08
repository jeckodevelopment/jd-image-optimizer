#!/usr/bin/env bash
set -euo pipefail
: "${JOOMLA_ROOT:?Use the disposable Joomla CI installation}"
: "${RUNNER_TEMP:?}"
root="$(pwd)"
bundles=("$root"/dist/pkg_jd_imageoptimizer-*.zip)
test "${#bundles[@]}" -eq 1
test -f "${bundles[0]}"

db() { mysql --protocol=TCP -h 127.0.0.1 -u joomla_test -N -B joomla_test -e "$1"; }
joomla() { (cd "$JOOMLA_ROOT" && php cli/joomla.php "$@" --no-interaction); }
package_id() { db "SELECT extension_id FROM ci_extensions WHERE type='package' AND element='pkg_jd_imageoptimizer'"; }

joomla extension:install --path="${bundles[0]}"
id="$(package_id)"
[[ "$id" =~ ^[0-9]+$ ]]
test "$(db "SELECT COUNT(*) FROM ci_extensions WHERE package_id=$id AND type='plugin' AND ((folder='media-action' AND element='jd_imageoptimizer' AND enabled=0) OR (folder='system' AND element='jd_imagefeedback' AND enabled=1))")" = 2
test -f "$JOOMLA_ROOT/media/plg_system_jd_imagefeedback/js/feedback.js"

db "UPDATE ci_extensions SET enabled=1 WHERE package_id=$id AND folder='media-action'"
joomla extension:install --path="${bundles[0]}"
test "$(package_id)" = "$id"
test "$(db "SELECT COUNT(*) FROM ci_extensions WHERE package_id=$id AND type='plugin' AND enabled=1")" = 2

# Joomla's Uri::base() treats cli-server as CLI; set an explicit site base
# only in the disposable CI installation to avoid /administrator/media URLs.
# Disable first-run onboarding and statistics only in the disposable database.
# Guided tours can redirect the browser away from the page being tested.
db "UPDATE ci_extensions SET enabled=0 WHERE type='plugin' AND folder='system' AND element IN ('guidedtours','stats');"
php -r '
    $path = $argv[1];
    $config = file_get_contents($path);
    $value = "public " . chr(36) . "live_site = " . var_export("http://127.0.0.1:8080", true) . ";";
    $pattern = "~public\\s+\\x24live_site\\s*=\\s*[^;]*;~";
    $config = preg_replace($pattern, $value, $config, 1, $count);
    if ($count !== 1) { throw new RuntimeException("Missing live_site configuration"); }
    file_put_contents($path, $config);
' "$JOOMLA_ROOT/configuration.php"
# Local ephemeral web server only. CLI installation happens in a separate
# process: do not let its HTTP fixture execute stale cached baseline bytecode.
(cd "$JOOMLA_ROOT" && exec php -d opcache.enable_cli=0 -S 127.0.0.1:8080 -t "$JOOMLA_ROOT") > "$RUNNER_TEMP/joomla-web.log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; tail -n 80 "$RUNNER_TEMP/joomla-web.log"' EXIT
for i in {1..30}; do
  if curl -fsS http://127.0.0.1:8080/administrator/index.php >/dev/null; then break; fi
  sleep 1
done

curl -fsS http://127.0.0.1:8080/administrator/index.php >/dev/null
node tests/image-optimizer-runtime.mjs

joomla extension:remove "$id"
test -z "$(package_id)"
test "$(db "SELECT COUNT(*) FROM ci_extensions WHERE type='plugin' AND ((folder='media-action' AND element='jd_imageoptimizer') OR (folder='system' AND element='jd_imagefeedback'))")" = 0
test ! -e "$JOOMLA_ROOT/media/plg_system_jd_imagefeedback/js/feedback.js"

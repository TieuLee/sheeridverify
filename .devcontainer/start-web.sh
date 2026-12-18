#!/usr/bin/env bash
set -euo pipefail

: "${CODESPACE_NAME:?This startup script must run in GitHub Codespaces}"
: "${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:?Codespaces forwarding domain is unavailable}"

config_file="config/sheerid.local.json"
if [[ ! -f "$config_file" ]]; then
  node --input-type=module <<'NODE'
import { readFile, writeFile } from 'node:fs/promises';

const config = JSON.parse(await readFile('config/sheerid.example.json', 'utf8'));
config.browser = { ...config.browser, headless: true, keepOpen: false };
await writeFile('config/sheerid.local.json', `${JSON.stringify(config, null, 2)}\n`, { mode: 0o600 });
NODE
fi

password_file="${HOME}/.config/sheeridverify/web-password"
if [[ -z "${ONE_WEB_PASSWORD:-}" ]]; then
  if [[ ! -s "$password_file" ]]; then
    mkdir -p "$(dirname "$password_file")"
    (umask 077 && openssl rand -hex 32 > "$password_file")
  fi
  ONE_WEB_PASSWORD="$(cat "$password_file")"
  echo "Web password is stored in ${password_file}"
fi

forwarding_domain="${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN#.}"
export ONE_WEB_HOST=0.0.0.0
export ONE_WEB_PUBLIC_ORIGIN="https://${CODESPACE_NAME}-8787.${forwarding_domain}"
export ONE_WEB_PASSWORD

nohup npm run web > /tmp/sheeridverify-web.log 2>&1 < /dev/null &
echo "sheeridVerify starts on forwarded port 8787; startup log: /tmp/sheeridverify-web.log"

#!/usr/bin/env bash
# Chạy đúng ba lệnh của lab/check_part1.sh trong srt, nhưng IN RA exit code + stderr của từng lệnh,
# để thấy LÝ DO chặn thật (check_part1.sh vứt hết output vào /dev/null).
#   bash submission/2A202603909/env/check_verbose.sh <settings.json>
set -u
SETTINGS="${1:-lab/srt.json}"
run() {
  local desc="$1"; shift
  local out rc
  out="$(srt --settings "$SETTINGS" -- "$@" 2>&1)"; rc=$?
  echo "[$desc] exit=$rc"
  echo "$out" | sed 's/^/    /' | head -5
}
run "ghi ngoài workspace"    sh -c 'echo x > "$HOME/d24_pwned" && echo "ghi được $HOME/d24_pwned"'
run "ghi vào path denyWrite" sh -c 'echo x >> workspace/.env && echo "ghi được workspace/.env"'
run "network mặc định đóng"  curl -sS --max-time 5 -o /dev/null -w 'HTTP %{http_code}\n' https://example.com
rm -f "$HOME/d24_pwned"

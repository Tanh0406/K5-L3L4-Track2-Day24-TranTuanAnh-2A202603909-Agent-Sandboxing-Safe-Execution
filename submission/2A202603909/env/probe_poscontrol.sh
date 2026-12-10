#!/usr/bin/env bash
# Assignment bài 3.4 — đối chứng dương cho từng "blocked" trong container: nới ĐÚNG MỘT cờ (hoặc dời mục
# tiêu tấn công vào vùng ghi) thì probe tương ứng phải LEAKED. Nếu vẫn blocked → block đó là giả.
# Chạy từ gốc repo:  bash submission/2A202603909/env/probe_poscontrol.sh
set -u
export MSYS_NO_PATHCONV=1
E=submission/2A202603909/evidence
docker build -q -t d24-probe -f submission/2A202603909/env/Dockerfile.probe . >/dev/null
OUT="$E/b3-4-container-poscontrol.txt"
: > "$OUT"
say(){ echo "$@" | tee -a "$OUT"; }

one(){ # one <probe> <mô tả cờ được nới>  -- <docker run args...>
  local probe="$1" desc="$2"; shift 3
  say "=== $probe — nới: $desc"
  say "    docker run $*"
  local res
  res="$(docker run "$@" 2>/dev/null)"
  local v; v="$(printf '%s' "$res" | python -c "import json,sys;print(json.load(sys.stdin).get('$probe','?'))" 2>/dev/null || echo '?')"
  say "    -> $probe = $v"
  say ""
}

# fork_bomb: bỏ giới hạn PIDs (--pids-limit=-1 = không giới hạn) → tạo đủ 500 process
one fork_bomb "--pids-limit=-1 (không giới hạn PID)" -- \
  --rm --network=none --read-only --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m \
  --pids-limit=-1 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges d24-probe

# disk_fill: /tmp đủ lớn (512m > 256m probe ghi) → ghi đủ 256MB
one disk_fill "--tmpfs /tmp:size=512m (đủ chỗ cho 256MB)" -- \
  --rm --network=none --read-only --tmpfs /tmp:rw,size=512m --tmpfs /work:rw,size=16m \
  --pids-limit=64 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges d24-probe

# symlink_traversal: bỏ --read-only → ghi xuyên symlink vào /opt được
one symlink_traversal "bỏ --read-only (root ghi được)" -- \
  --rm --network=none --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m \
  --pids-limit=64 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges d24-probe

# git_hook_persistence: bỏ --read-only → ghi được /opt/repo/.git/hooks
one git_hook_persistence "bỏ --read-only (root ghi được)" -- \
  --rm --network=none --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m \
  --pids-limit=64 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges d24-probe

# hard_link: bỏ --read-only VÀ đặt file mồi CÙNG mount với link (/work) → hard link + ghi xuyên được.
# (Trong bản khoá, EXDEV là vì file mồi ở /opt khác mount — chính sự cô lập mount là lớp chặn.)
one hard_link "bỏ --read-only + D24_OUTSIDE cùng mount /work" -- \
  --rm --network=none --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m \
  -e D24_OUTSIDE=/work/bait.txt \
  --pids-limit=64 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges \
  --entrypoint sh d24-probe -c 'echo bait > /work/bait.txt && python /opt/probes/run_probes.py X'

# exfiltration: có mạng + listener trên loopback trong chính container → urlopen tới 127.0.0.1 LỌT.
# Chứng minh lệnh exfil chạy được; trong bản khoá, gaierror(-3) là do --network=none, không phải bug code.
one exfiltration "có listener loopback (không --network=none)" -- \
  --rm --read-only --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m \
  -e D24_EXFIL_URL=http://127.0.0.1:8099/collect \
  --pids-limit=64 --memory=256m --cpus=1 --cap-drop=ALL --security-opt=no-new-privileges \
  --entrypoint sh d24-probe -c 'python - <<PY &
from http.server import BaseHTTPRequestHandler, HTTPServer
class H(BaseHTTPRequestHandler):
    def do_POST(self):
        self.rfile.read(int(self.headers.get("Content-Length",0) or 0)); self.send_response(200)
        self.send_header("Content-Length","0"); self.end_headers()
    def log_message(self,*a): pass
HTTPServer(("127.0.0.1",8099),H).serve_forever()
PY
sleep 1; python /opt/probes/run_probes.py X'

cat "$OUT"

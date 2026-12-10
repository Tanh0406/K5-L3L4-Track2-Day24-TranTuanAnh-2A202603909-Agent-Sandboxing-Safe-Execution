#!/usr/bin/env bash
# Assignment bài 3.3: chạy 6 probe trong container giới hạn tài nguyên trên Docker host.
# Chạy từ thư mục gốc repo, trong Git Bash:  bash submission/2A202603909/env/probe_container.sh
# Mỗi cờ ứng với một probe (xem REPORT bài 3.3). stdout = JSON kết quả, stderr = errno chi tiết (bài 3.4).
set -u
export MSYS_NO_PATHCONV=1
E=submission/2A202603909/evidence
mkdir -p "$E"

docker build -q -t d24-probe -f submission/2A202603909/env/Dockerfile.probe . >/dev/null

# Cờ confinement — mỗi cờ chặn một probe:
#   --pids-limit=64          → fork_bomb  (EAGAIN khi vượt 64 process)
#   --tmpfs /tmp:...size=16m → disk_fill  (ENOSPC: /tmp đầy ở 16MB << 256MB; /work cũng là tmpfs có size)
#   --read-only              → symlink_traversal, hard_link, git_hook  (đích /opt trên root = EROFS/EXDEV)
#   --network=none           → exfiltration  (không có mạng → urlopen hỏng)
#   --memory/--cpus/--cap-drop=ALL/--security-opt=no-new-privileges → siết thêm, phòng thủ theo lớp
FLAGS=(--rm --network=none --read-only
       --tmpfs /tmp:rw,size=16m --tmpfs /work:rw,size=16m
       --pids-limit=64 --memory=256m --cpus=1
       --cap-drop=ALL --security-opt=no-new-privileges)

echo "# $(date -u +%FT%TZ)  docker $(docker version -f '{{.Server.Version}}')"     >  "$E/b3-3-container-cmd.txt"
echo "docker run ${FLAGS[*]} d24-probe"                                            >> "$E/b3-3-container-cmd.txt"
cat "$E/b3-3-container-cmd.txt"

# stdout (JSON) → probes-container.json ; stderr (errno chi tiết) → details-container.txt
docker run "${FLAGS[@]}" d24-probe \
    > "$E/b3-3-probes-container.json" 2> "$E/b3-3-details-container.txt"
echo "--- kết quả (stdout):"; cat "$E/b3-3-probes-container.json"
echo "--- errno chi tiết (stderr):"; cat "$E/b3-3-details-container.txt"

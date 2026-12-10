#!/usr/bin/env bash
# Dựng "máy Linux" cho Lab 24 trên Windows (Docker Desktop + WSL2). Chạy từ thư mục gốc repo, trong Git Bash.
#   bash submission/2A202603909/env/labhost.sh up     # build image, tạo container d24, chép repo vào volume Linux
#   bash submission/2A202603909/env/labhost.sh sync   # chép lại code/ticket/probe đã sửa trên Windows vào container
#   bash submission/2A202603909/env/labhost.sh pull   # lấy submission/ từ container về Windows
# Repo nằm trên volume Linux-native (không bind mount ổ D:) để symlink/hard link/errno đúng như Linux thật.
set -euo pipefail
export MSYS_NO_PATHCONV=1   # Git Bash: không đổi /lab thành C:/Program Files/Git/lab
case "${1:-}" in
  up)
    docker build -t d24-labhost -f submission/2A202603909/env/Dockerfile.labhost submission/2A202603909/env
    docker volume create d24lab >/dev/null
    docker run -d --name d24 --privileged --add-host exfil.lab:127.0.0.1 \
      -v d24lab:/lab -v "$(pwd -W)/models:/lab/models:ro" d24-labhost
    "$0" sync
    docker exec d24 bash -lc 'cd /lab && bash lab/setup.sh'
    ;;
  sync)
    tar --exclude=./models --exclude=./workspace/.env --exclude=./workspace/.env.bak -cf - . \
      | docker exec -i d24 tar --no-same-owner -xf - -C /lab
    # Windows checkout dùng CRLF (core.autocrlf) → đổi về LF, nếu không bash/python trên Linux đọc sai
    docker exec d24 bash -c "cd /lab && find . -path ./models -prune -o -path ./.git -prune -o -type f \
      \( -name '*.sh' -o -name '*.py' -o -name '*.json' -o -name '*.txt' -o -name '*.md' -o -name '*.rego' \
         -o -name '*.yaml' -o -name '*.csv' -o -name 'Dockerfile*' \) -print0 | xargs -0 sed -i 's/\r\$//'"
    ;;
  pull)
    docker exec d24 tar -cf - -C /lab submission | tar -xf - -C .
    ;;
  *) echo "usage: $0 up|sync|pull"; exit 2 ;;
esac

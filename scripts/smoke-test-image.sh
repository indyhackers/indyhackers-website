#!/bin/sh
# Starts a built image on an empty database, with the same restrictions as
# production (see .github/workflows/cd.yaml), and checks that it serves the API
# and the site. Usage: scripts/smoke-test-image.sh <image>
set -eu

image=$1
name="indyhackers-smoke-$$"
trap 'docker rm -f "$name" >/dev/null 2>&1 || true' EXIT

docker run -d --name "$name" \
  --user 1001:1001 --cap-drop ALL --security-opt no-new-privileges \
  --memory 1g --pids-limit 512 \
  --tmpfs /pb_data:uid=1001,gid=1001 \
  -p 127.0.0.1::8090 "$image" >/dev/null
url="http://$(docker port "$name" 8090/tcp | head -n 1)"

for _ in $(seq 30); do
  if curl -fsS "$url/api/health" >/dev/null 2>&1; then
    curl -fsS "$url/" | grep -q '<div id="app"'
    curl -fsS "$url/api/collections/jobs/records?perPage=1" >/dev/null
    echo "ok: $image starts and serves the API and the site"
    exit 0
  fi
  sleep 1
done

echo "failed: $image did not become healthy" >&2
docker logs "$name" >&2
exit 1

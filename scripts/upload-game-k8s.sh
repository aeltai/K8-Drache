#!/usr/bin/env bash
set -euo pipefail

NAMESPACE="${NAMESPACE:-default}"
RELEASE="${RELEASE:-drache}"
GAME_DIR="${GAME_DIR:-./game}"
POD_NAME="${POD_NAME:-${RELEASE}-k8-drache-upload}"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GAME_DIR="${GAME_DIR:-${ROOT_DIR}/game}"

if [[ ! -f "${GAME_DIR}/DracheIsolationRemastered.exe" ]]; then
    echo "ERROR: Expected ${GAME_DIR}/DracheIsolationRemastered.exe" >&2
    exit 1
fi

CLAIM_NAME="${RELEASE}-k8-drache-game"

kubectl -n "${NAMESPACE}" run "${POD_NAME}" --rm -i --restart=Never \
    --image=alpine:3.20 --command -- sh -c 'sleep 3600' \
    --overrides="$(cat <<EOF
{
  "spec": {
    "containers": [{
      "name": "upload",
      "image": "alpine:3.20",
      "command": ["sh", "-c", "sleep 3600"],
      "stdin": true,
      "tty": true,
      "volumeMounts": [{
        "name": "game",
        "mountPath": "/game"
      }]
    }],
    "volumes": [{
      "name": "game",
      "persistentVolumeClaim": {
        "claimName": "${CLAIM_NAME}"
      }
    }]
  }
}
EOF
)" &

sleep 3
kubectl -n "${NAMESPACE}" wait --for=condition=Ready "pod/${POD_NAME}" --timeout=60s
kubectl -n "${NAMESPACE}" cp "${GAME_DIR}/." "${POD_NAME}:/game/"
kubectl -n "${NAMESPACE}" delete pod "${POD_NAME}" --wait=true

echo "==> Game files uploaded to PVC ${CLAIM_NAME}"

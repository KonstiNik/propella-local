#!/usr/bin/env bash
set -euo pipefail

PARALLEL=${1:-4}
MODEL="propella-1-4b.gguf"
PORT=8000

echo "Starting llama-server (parallel=$PARALLEL)..."
llama-server -m "$MODEL" -ngl 99 --port "$PORT" --parallel "$PARALLEL" &
SERVER_PID=$!
trap "echo 'Stopping server...'; kill $SERVER_PID 2>/dev/null; wait $SERVER_PID 2>/dev/null" EXIT

echo "Waiting for server to be ready..."
until curl -sf "http://localhost:$PORT/health" > /dev/null 2>&1; do sleep 1; done
echo "Server ready."

uv run python main.py \
    --input examples/documents.jsonl \
    --output results/annotations.jsonl \
    --parallel "$PARALLEL" \
    --port "$PORT"

echo "Done."

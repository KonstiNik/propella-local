#!/usr/bin/env bash
set -euo pipefail

# Usage: ./execute_examples.sh [input] [output] [parallel]
#   ./execute_examples.sh                                          # defaults
#   ./execute_examples.sh data/dolci/documents.jsonl results/dolci/annotations.jsonl
#   ./execute_examples.sh data/dolci/documents.jsonl results/dolci/annotations.jsonl 2

INPUT=${1:-examples/documents.jsonl}
OUTPUT=${2:-results/annotations.jsonl}
PARALLEL=${3:-4}
MODEL="propella-1-4b.gguf"
PORT=8000

echo "Starting llama-server (parallel=$PARALLEL)..."
llama-server -m "$MODEL" -ngl 99 --port "$PORT" --parallel "$PARALLEL" &
SERVER_PID=$!
trap "echo 'Stopping server...'; kill $SERVER_PID 2>/dev/null; wait $SERVER_PID 2>/dev/null" EXIT

echo "Waiting for server to be ready..."
until curl -sf "http://localhost:$PORT/health" > /dev/null 2>&1; do sleep 1; done
echo "Server ready."

echo "Input:  $INPUT"
echo "Output: $OUTPUT"

uv run python main.py \
    --input "$INPUT" \
    --output "$OUTPUT" \
    --parallel "$PARALLEL" \
    --port "$PORT"

echo "Done."

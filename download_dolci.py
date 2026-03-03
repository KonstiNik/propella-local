"""Download a sample from the Dolci-Instruct-SFT dataset.

Streams from HuggingFace, picks one sample per domain, flattens
messages into a single text field, and writes JSONL for main.py.

Usage:
    uv run python download_dolci.py                     # 1 per domain (default)
    uv run python download_dolci.py --per-domain 3      # 3 per domain
    uv run python download_dolci.py --seed 42           # different seed = different samples
    uv run python download_dolci.py --pool 200          # buffer 200 candidates per domain before picking
    uv run python download_dolci.py --output data/dolci/documents.jsonl
"""

import argparse
import json
import os
import random
import sys

from datasets import load_dataset


def flatten_messages(messages: list[dict]) -> str:
    """Convert a list of {role, content} messages into flat text."""
    parts = []
    for msg in messages:
        role = msg.get("role", "unknown").capitalize()
        content = (msg.get("content") or "").strip()
        if content:
            parts.append(f"{role}: {content}")
    return "\n\n".join(parts)


def main():
    parser = argparse.ArgumentParser(description="Download Dolci-Instruct-SFT sample")
    parser.add_argument("--per-domain", type=int, default=1, help="samples per domain")
    parser.add_argument("--seed", type=int, default=0, help="random seed (0 = take first encountered)")
    parser.add_argument("--pool", type=int, default=100, help="candidates to buffer per domain before picking")
    parser.add_argument("--output", default="data/dolci/documents.jsonl")
    args = parser.parse_args()

    print("Streaming dataset...", file=sys.stderr)
    ds = load_dataset("allenai/Dolci-Instruct-SFT", split="train", streaming=True)

    target_domains = {"Chat", "Coding", "Math", "Multilingual", "Other", "Precise IF", "Safety", "Science"}

    # Phase 1: buffer a pool of candidates per domain
    pool: dict[str, list] = {d: [] for d in target_domains}
    for row in ds:
        domain = row.get("domain", "unknown")
        if domain not in target_domains:
            continue
        if len(pool[domain]) < args.pool:
            pool[domain].append(row)
        if all(len(v) >= args.pool for v in pool.values()):
            break

    print(f"Buffered pool: {', '.join(f'{d}={len(rows)}' for d, rows in sorted(pool.items()))}", file=sys.stderr)

    # Phase 2: pick samples from pool
    if args.seed:
        rng = random.Random(args.seed)
        for domain in pool:
            rng.shuffle(pool[domain])

    results = []
    idx = 0
    for domain in sorted(pool.keys()):
        for row in pool[domain][:args.per_domain]:
            idx += 1
            text = flatten_messages(row["messages"])
            doc = {
                "id": str(idx),
                "text": text,
                "dolci_id": row.get("id", ""),
                "source_dataset": row.get("source_dataset", ""),
                "domain": domain,
            }
            results.append(doc)
            print(f"  [{idx}] domain={domain} source={row.get('source_dataset', '?')}", file=sys.stderr)

    os.makedirs(os.path.dirname(args.output), exist_ok=True)
    with open(args.output, "w") as f:
        for doc in results:
            f.write(json.dumps(doc, ensure_ascii=False) + "\n")

    print(f"\nWrote {len(results)} documents to {args.output}", file=sys.stderr)
    print(f"Domains covered: {sorted(pool.keys())}", file=sys.stderr)


if __name__ == "__main__":
    main()
    os._exit(0)  # force exit — HF streaming leaves background connections that hang during cleanup

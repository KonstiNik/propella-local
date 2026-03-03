import argparse
import asyncio
import json
import os
import sys

# propella.py reads property_descriptions.md from cwd at import time
os.chdir(os.path.join(os.path.dirname(__file__), "propella-1-4b"))
sys.path.insert(0, ".")

from openai import AsyncOpenAI
from propella import AnnotationResponse, create_messages, get_annotation_response_schema

RESPONSE_FORMAT = {
    "type": "json_schema",
    "json_schema": {
        "name": "AnnotationResponse",
        "schema": get_annotation_response_schema(flatten=True, compact_whitespace=True),
        "strict": True,
    },
}


async def annotate(client: AsyncOpenAI, doc: dict, semaphore: asyncio.Semaphore) -> dict:
    async with semaphore:
        try:
            response = await client.chat.completions.create(
                model="ellamind/propella-1-4b",
                messages=create_messages(doc["text"]),
                response_format=RESPONSE_FORMAT,
            )
            result = AnnotationResponse.model_validate_json(response.choices[0].message.content)
            return {**doc, **result.model_dump()}
        except Exception as e:
            print(f"[ERROR] doc {doc.get('id', '?')}: {e}", file=sys.stderr)
            return {**doc, "error": str(e)}


async def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--input", required=True)
    parser.add_argument("--output", required=True)
    parser.add_argument("--parallel", type=int, default=4)
    parser.add_argument("--port", type=int, default=8000)
    args = parser.parse_args()

    client = AsyncOpenAI(base_url=f"http://localhost:{args.port}/v1", api_key="EMPTY")
    semaphore = asyncio.Semaphore(args.parallel)

    # Read input (resolve path before chdir changed cwd)
    input_path = os.path.join(os.path.dirname(__file__) or ".", args.input)
    if not os.path.isabs(args.input) and not os.path.exists(input_path):
        input_path = args.input
    with open(input_path) as f:
        docs = [json.loads(line) for line in f if line.strip()]

    total = len(docs)
    print(f"Processing {total} documents with {args.parallel} parallel requests", file=sys.stderr)

    # Process all documents concurrently (bounded by semaphore)
    completed = 0

    async def annotate_and_track(doc):
        nonlocal completed
        result = await annotate(client, doc, semaphore)
        completed += 1
        print(f"[{completed}/{total}] done", file=sys.stderr)
        return result

    results = await asyncio.gather(*[annotate_and_track(doc) for doc in docs])

    # Write output
    output_path = os.path.join(os.path.dirname(__file__) or ".", args.output)
    if not os.path.isabs(args.output) and not os.path.exists(os.path.dirname(output_path)):
        output_path = args.output
    os.makedirs(os.path.dirname(output_path), exist_ok=True)
    with open(output_path, "w") as f:
        for result in results:
            f.write(json.dumps(result, ensure_ascii=False) + "\n")

    print(f"Results written to {output_path}", file=sys.stderr)


if __name__ == "__main__":
    asyncio.run(main())

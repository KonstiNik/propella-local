# propella-1-4b Local Deployment

## Approach

llama.cpp server on Apple Silicon (Metal GPU) with built-in JSON schema enforcement via GBNF grammar. OpenAI-compatible API — uses the model's bundled `inference_example.py` client as-is.

- **Model:** ellamind/propella-1-4b (4B params, Qwen3 architecture, BF16)
- **Memory:** ~8 GB unified memory (of 32 GB available)
- **Device:** MacBook Pro M3 via Metal (llama.cpp `-ngl 99`)
- **Structured output:** Server converts JSON schema to GBNF grammar internally, 100% schema-valid output guaranteed

## Setup

```bash
cd /path/to/propella-local

# 1. Install Python dependencies
uv add torch transformers accelerate gguf sentencepiece openai pydantic

# 2. Download model (~8.9 GB)
#    huggingface-cli doesn't work with uv (entrypoint script not generated), so we use snapshot_download
uv run python -c "from huggingface_hub import snapshot_download; snapshot_download('ellamind/propella-1-4b', local_dir='./propella-1-4b')"

# 3. Install llama.cpp
brew install llama.cpp

# 4. Convert model to GGUF
uv run python /opt/homebrew/bin/convert_hf_to_gguf.py ./propella-1-4b --outfile propella-1-4b.gguf --outtype bf16

# 5. Start the server
llama-server -m propella-1-4b.gguf -ngl 99 --port 8000

# 6. Run inference (in a separate terminal)
cd propella-1-4b && uv run python inference_example.py
```

## Key files from the model repo

| File | Purpose |
|---|---|
| `propella.py` | Bundled module — provides `create_messages`, `AnnotationResponse`, `get_annotation_response_schema` |
| `inference_example.py` | Client script — talks to llama-server via OpenAI-compatible API |
| `property_descriptions.md` | Loaded by `propella.py` at import time (must be in working directory) |
| `model-*.safetensors` | Original model weights (used for GGUF conversion) |

## Why llama.cpp over other options

| Option | Why not |
|---|---|
| SGLang (official) | CUDA only, no Metal support |
| MLX | `mlx_lm.server` has no structured output support; PR to add it was rejected |
| HF Transformers | No schema enforcement, ~3-8x slower than llama.cpp |
| Ollama | No strict JSON schema enforcement |

## Batch annotation

```bash
# Run handcrafted examples (default)
./execute_examples.sh

# Custom input/output with parallelism
./execute_examples.sh <input> <output> [parallel]
./execute_examples.sh data/dolci/documents.jsonl results/dolci/annotations.jsonl 4
```

- **Script:** `main.py` — async batch processing with configurable `--input`, `--output`, `--parallel`, `--port`
- Starts the llama-server, annotates all documents, stops the server

## Inspecting results

```bash
./inspect.sh [annotations.jsonl] [expected.jsonl]
./inspect.sh results/dolci/annotations.jsonl
```

Opens an HTML table in the browser comparing model output against expected annotations:
- Each cell shows the model value and the expected value (in grey) below it
- Green background = match, red = mismatch
- `one_sentence_description` is excluded (too subjective for exact match)
- HTML file is written next to the input (e.g., `results/dolci/annotations.html`)

**Expected annotations:** `examples/expected.jsonl` — same format as output, fill in fields you want to compare. Empty or id-only rows are ignored.

**Generating expected annotations:** Use `examples/annotation_prompt.md` as a prompt in a separate Claude session. It contains the full annotation framework and points to the input documents and output path.

## Dolci dataset

Download samples from [allenai/Dolci-Instruct-SFT](https://huggingface.co/datasets/allenai/Dolci-Instruct-SFT) (2.15M instruction-following conversations, 70 languages, 8 domains):

```bash
# Download 1 sample per domain (8 total)
uv run python download_dolci.py

# Different samples via seed, more per domain
uv run python download_dolci.py --seed 42 --per-domain 3

# Annotate
./execute_examples.sh data/dolci/documents.jsonl results/dolci/annotations.jsonl

# Inspect
./inspect.sh results/dolci/annotations.jsonl data/dolci/expected.jsonl
```

Conversations are flattened to `User: ...\n\nAssistant: ...` format. Metadata fields (`dolci_id`, `source_dataset`, `domain`) are preserved as pass-through.

## Optional: Quantization

With 32GB you can run full BF16. If you want faster inference with minimal quality loss:

```bash
llama-quantize propella-1-4b.gguf propella-1-4b-Q8_0.gguf Q8_0
```

Q8_0 (~4.3 GB) gives ~2x speed improvement over BF16 (~8 GB).

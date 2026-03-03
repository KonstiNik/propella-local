#!/usr/bin/env bash
set -euo pipefail

INPUT=${1:-results/annotations.jsonl}
EXPECTED=${2:-examples/expected.jsonl}

uv run python -c "
import json
import pandas as pd

df = pd.read_json('$INPUT', lines=True)

expected = []
try:
    with open('$EXPECTED') as f:
        expected = [json.loads(line) for line in f if line.strip()]
except FileNotFoundError:
    pass

has_expected = expected and any(len(row) > 1 for row in expected)
metadata_cols = {'id', 'text', 'one_sentence_description', 'dolci_id', 'source_dataset', 'domain', 'error'}
annotation_cols = [c for c in df.columns if c not in metadata_cols]
has_summary = 'one_sentence_description' in df.columns

html = '<html><head><style>'
html += 'body { font-family: sans-serif; margin: 20px; }'
html += 'table { border-collapse: collapse; margin: 20px 0; font-size: 13px; }'
html += 'th, td { border: 1px solid #ddd; padding: 6px 8px; text-align: left; vertical-align: top; }'
html += 'th { background: #f5f5f5; position: sticky; top: 0; }'
html += '.exp { color: #999; font-size: 12px; }'
html += '</style></head><body>'
if has_summary:
    html += '<h2>Summaries</h2>'
    html += '<table><thead><tr><th>ID</th><th>Model Summary</th></tr></thead><tbody>'
    for _, row in df.iterrows():
        html += f'<tr><td>{row.get(\"id\")}</td><td>{row.get(\"one_sentence_description\", \"\")}</td></tr>'
    html += '</tbody></table>'

html += '<h2>Model vs Expected</h2>'
html += '<p style=\"font-size:13px;color:#666\">Black = model output, <span style=\"color:#999\">grey = expected</span>. Green = match, red = mismatch.</p>'
html += '<table><thead><tr><th>ID</th>'
for col in annotation_cols:
    html += f'<th>{col}</th>'
html += '</tr></thead><tbody>'

if has_expected:
    exp_by_id = {str(r.get('id')): r for r in expected if len(r) > 1}

for _, row in df.iterrows():
    doc_id = str(row.get('id'))
    exp = exp_by_id.get(doc_id, {}) if has_expected else {}
    html += '<tr>'
    html += f'<td>{doc_id}</td>'
    for col in annotation_cols:
        model_val = str(row.get(col, ''))
        if exp and col in exp:
            exp_val = str(exp.get(col, ''))
            match = model_val == exp_val
            bg = '#d4edda' if match else '#f8d7da'
            html += f'<td style=\"background:{bg}\">{model_val}<br><span class=\"exp\">{exp_val}</span></td>'
        else:
            html += f'<td>{model_val}</td>'
    html += '</tr>'

html += '</tbody></table></body></html>'

import os
out_html = os.path.splitext('$INPUT')[0] + '.html'
os.makedirs(os.path.dirname(out_html) or '.', exist_ok=True)
with open(out_html, 'w') as f:
    f.write(html)
print(out_html)
"

open "${INPUT%.jsonl}.html"

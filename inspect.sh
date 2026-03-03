#!/usr/bin/env bash
set -euo pipefail

INPUT=${1:-results/annotations.jsonl}
EXPECTED=${2:-examples/expected.jsonl}

uv run python -c "
import json
import pandas as pd

df = pd.read_json('$INPUT', lines=True)

# Load expected results if they exist and have actual annotations
expected = []
try:
    with open('$EXPECTED') as f:
        expected = [json.loads(line) for line in f if line.strip()]
except FileNotFoundError:
    pass

# Check if expected has any annotation fields (more than just 'id')
has_expected = expected and any(len(row) > 1 for row in expected)

if has_expected:
    df_exp = pd.DataFrame(expected)
    # Only keep expected rows that have annotations
    df_exp = df_exp[df_exp.columns[df_exp.notna().any()]]
    if len(df_exp.columns) > 1:
        annotation_cols = [c for c in df.columns if c not in ('id', 'text')]
        html = '<html><head><style>'
        html += 'table { border-collapse: collapse; margin: 20px 0; }'
        html += 'th, td { border: 1px solid #ddd; padding: 8px; text-align: left; }'
        html += 'th { background: #f5f5f5; }'
        html += '.match { background: #d4edda; }'
        html += '.mismatch { background: #f8d7da; }'
        html += 'h2 { font-family: sans-serif; }'
        html += '</style></head><body>'
        html += '<h2>Results</h2>'
        html += df.to_html(index=False)
        html += '<h2>Expected</h2>'
        html += df_exp.to_html(index=False)

        # Build comparison for rows that have expected annotations
        exp_by_id = {str(r.get('id')): r for r in expected if len(r) > 1}
        if exp_by_id:
            rows = []
            for _, row in df.iterrows():
                exp = exp_by_id.get(str(row.get('id')))
                if not exp:
                    continue
                for col in annotation_cols:
                    if col in exp:
                        actual = str(row.get(col, ''))
                        expect = str(exp.get(col, ''))
                        match = actual == expect
                        rows.append({'id': row['id'], 'field': col, 'actual': actual, 'expected': expect, 'match': match})
            if rows:
                df_cmp = pd.DataFrame(rows)
                html += '<h2>Comparison</h2>'
                def highlight(row):
                    color = '#d4edda' if row['match'] else '#f8d7da'
                    return [f'background-color: {color}'] * len(row)
                html += df_cmp.style.apply(highlight, axis=1).to_html()

        html += '</body></html>'
        with open('results/annotations.html', 'w') as f:
            f.write(html)
    else:
        df.to_html('results/annotations.html')
else:
    df.to_html('results/annotations.html')
"

open results/annotations.html

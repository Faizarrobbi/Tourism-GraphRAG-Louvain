"""Check recorded evaluation CSVs and recompute summary. Python 3 stdlib only."""
from pathlib import Path
import csv
p = Path(__file__).parent
with (p/'evaluation_results.csv').open(encoding='utf-8', newline='') as f:
    rows = list(csv.DictReader(f))
with (p/'token_usage.csv').open(encoding='utf-8', newline='') as f:
    token_rows = list(csv.DictReader(f))
assert len(rows) == 5
assert len({r['question_id'] for r in rows}) == len(rows)
assert len(token_rows) == 15
scores = {m: sum(float(r[m+'_judge_score']) for r in rows) for m in ('baseline','graphrag')}
assert all(float(r[m+'_judge_score']) in (0,0.5,1) for r in rows for m in scores)
totals = {m: sum(int(r['total_tokens']) for r in token_rows if r['method']==m) for m in ('baseline','graphrag','judge')}
assert all(int(r['prompt_tokens'])+int(r['completion_tokens']) == int(r['total_tokens']) for r in token_rows)
for m,s in scores.items():
    print(f'{m}: {s:g}/{len(rows)}, {s/len(rows)*100:.1f}%')
print('Token:', totals)
print(f"Pengurangan token: {(totals['baseline']-totals['graphrag'])/totals['baseline']*100:.2f}%")

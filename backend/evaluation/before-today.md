# For You evaluation — before, investors today

Dataset: test/recommender/matching_fixture.json (stage 'other' left out; no text, so the text part of the score is not measured). Relevance comes from stated sectors, stages, tickets and money.

## Investor lists (startups) — 104 users

| Measure | Value |
|---|---|
| Cards per list | 20.000 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.000 |
| Cards not raising (share) | 0.879 |
| Cards whose money doesn't fit (share) | 0.001 |
| Relevant items hidden by the filters (share) | 0.860 |
| Precision@10 | 0.112 |
| NDCG@10 | 0.165 |
| HitRate@10 | 0.644 |
| Ticket fit@10 | 0.094 |
| Miscalibration C_KL@20 (lower is better) | 0.435 |
| Distinct sectors in top 10 | 2.962 |
| Raising startups shown to someone (share) | 0.280 |
| 1 bookmark raises its sector in the top 10 (share) | 1.000 |
|   mean change | 1.317 |
| 👎 removes the card (share) | 1.000 |
|   same-sector cards change | -0.221 |

| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |
|---|---|---|---|---|
| random | 0.138 | 0.406 | 0.663 | 2.582 |
| filter_only | 0.091 | 0.338 | 0.596 | 2.650 |

## Founder lists (investors) — all — 235 users

| Measure | Value |
|---|---|
| Cards per list | 12.651 |
| Empty lists (share) | 0.136 |
| Lists under 20 cards (share) | 0.400 |
| Cards whose money doesn't fit (share) | 0.005 |
| Relevant items hidden by the filters (share) | 0.395 |
| Precision@10 | 0.446 |
| NDCG@10 | 0.645 |
| HitRate@10 | 0.625 |
| Ticket fit@10 | 0.047 |
| Miscalibration C_KL@20 (lower is better) | 1.942 |

| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |
|---|---|---|---|---|
| random | 0.120 | 0.387 | 0.638 | 2.779 |
| filter_only | 0.122 | 0.431 | 0.651 | 2.777 |

## Founder lists (investors) — raising — 93 users

| Measure | Value |
|---|---|
| Cards per list | 3.333 |
| Empty lists (share) | 0.258 |
| Lists under 20 cards (share) | 0.903 |
| Cards whose money doesn't fit (share) | 0.015 |
| Relevant items hidden by the filters (share) | 0.882 |
| Precision@10 | 0.119 |
| NDCG@10 | 0.225 |
| HitRate@10 | 0.280 |
| Ticket fit@10 | 0.047 |
| Miscalibration C_KL@20 (lower is better) | 3.262 |

## Founder lists (investors) — open_not_raising — 134 users

| Measure | Value |
|---|---|
| Cards per list | 19.873 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.015 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.000 |
| Precision@10 | 0.699 |
| NDCG@10 | 0.976 |
| HitRate@10 | 0.903 |
| Ticket fit@10 | – |
| Miscalibration C_KL@20 (lower is better) | 1.256 |

## Founder lists (investors) — closed — 8 users

| Measure | Value |
|---|---|
| Cards per list | 0.000 |
| Empty lists (share) | 1.000 |
| Lists under 20 cards (share) | 1.000 |
| Cards whose money doesn't fit (share) | – |
| Relevant items hidden by the filters (share) | 1.000 |
| Precision@10 | 0.000 |
| NDCG@10 | 0.000 |
| HitRate@10 | 0.000 |
| Ticket fit@10 | – |
| Miscalibration C_KL@20 (lower is better) | – |

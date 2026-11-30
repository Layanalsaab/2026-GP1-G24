# For You evaluation — after, investors stored

Dataset: test/recommender/matching_fixture.json (stage 'other' left out; no text, so the text part of the score is not measured). Relevance comes from stated sectors, stages, tickets and money.

## Investor lists (startups) — 104 users

| Measure | Value |
|---|---|
| Cards per list | 19.962 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.010 |
| Cards not raising (share) | 0.000 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.003 |
| Precision@10 | 0.789 |
| NDCG@10 | 0.988 |
| HitRate@10 | 0.962 |
| Ticket fit@10 | 0.629 |
| Miscalibration C_KL@20 (lower is better) | 0.837 |
| Distinct sectors in top 10 | 3.788 |
| Raising startups shown to someone (share) | 0.989 |
| 1 bookmark raises its sector in the top 10 (share) | 0.971 |
|   mean change | 1.702 |
| 👎 removes the card (share) | 1.000 |
|   same-sector cards change | -0.096 |

| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |
|---|---|---|---|---|
| random | 0.138 | 0.406 | 0.663 | 2.582 |
| filter_only | 0.091 | 0.338 | 0.596 | 2.650 |

## Founder lists (investors) — all — 235 users

| Measure | Value |
|---|---|
| Cards per list | 19.928 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.009 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.000 |
| Precision@10 | 0.727 |
| NDCG@10 | 0.980 |
| HitRate@10 | 0.923 |
| Ticket fit@10 | 0.331 |
| Miscalibration C_KL@20 (lower is better) | 1.251 |

| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |
|---|---|---|---|---|
| random | 0.120 | 0.387 | 0.638 | 2.779 |
| filter_only | 0.122 | 0.431 | 0.651 | 2.777 |

## Founder lists (investors) — raising — 93 users

| Measure | Value |
|---|---|
| Cards per list | 20.000 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.000 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.000 |
| Precision@10 | 0.748 |
| NDCG@10 | 0.985 |
| HitRate@10 | 0.946 |
| Ticket fit@10 | 0.331 |
| Miscalibration C_KL@20 (lower is better) | 1.253 |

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
| Cards per list | 20.000 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.000 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.000 |
| Precision@10 | 0.963 |
| NDCG@10 | 1.000 |
| HitRate@10 | 1.000 |
| Ticket fit@10 | – |
| Miscalibration C_KL@20 (lower is better) | 1.149 |

# For You evaluation — before, investors stored

Dataset: test/recommender/matching_fixture.json (stage 'other' left out; no text, so the text part of the score is not measured). Relevance comes from stated sectors, stages, tickets and money.

## Investor lists (startups) — 104 users

| Measure | Value |
|---|---|
| Cards per list | 20.000 |
| Empty lists (share) | 0.000 |
| Lists under 20 cards (share) | 0.000 |
| Cards not raising (share) | 0.512 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.018 |
| Precision@10 | 0.445 |
| NDCG@10 | 0.540 |
| HitRate@10 | 0.952 |
| Ticket fit@10 | 0.353 |
| Miscalibration C_KL@20 (lower is better) | 0.273 |
| Distinct sectors in top 10 | 2.587 |
| Raising startups shown to someone (share) | 0.946 |
| 1 bookmark raises its sector in the top 10 (share) | 1.000 |
|   mean change | 1.240 |
| 👎 removes the card (share) | 1.000 |
|   same-sector cards change | -0.211 |

| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |
|---|---|---|---|---|
| random | 0.138 | 0.406 | 0.663 | 2.582 |
| filter_only | 0.091 | 0.338 | 0.596 | 2.650 |

## Founder lists (investors) — all — 235 users

| Measure | Value |
|---|---|
| Cards per list | 19.247 |
| Empty lists (share) | 0.034 |
| Lists under 20 cards (share) | 0.043 |
| Cards whose money doesn't fit (share) | 0.000 |
| Relevant items hidden by the filters (share) | 0.050 |
| Precision@10 | 0.690 |
| NDCG@10 | 0.943 |
| HitRate@10 | 0.889 |
| Ticket fit@10 | 0.210 |
| Miscalibration C_KL@20 (lower is better) | 1.256 |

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
| Relevant items hidden by the filters (share) | 0.033 |
| Precision@10 | 0.737 |
| NDCG@10 | 0.976 |
| HitRate@10 | 0.946 |
| Ticket fit@10 | 0.210 |
| Miscalibration C_KL@20 (lower is better) | 1.255 |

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

"""Measures For You on the project dataset (test/recommender/matching_fixture.json), with fixed rules.

Every dataset investor and every startup (as its founder's only startup) goes through the real server
code (app.recommend.for_you). Relevance comes from what each person stated (sectors, stages, tickets,
money), so the numbers say how well For You follows what people asked for, not whether they liked it.
The rules and measures here are frozen: run the same file before and after a logic change.

    .venv/bin/python -m scripts.evaluate --label before
    .venv/bin/python -m scripts.evaluate --compare before after
"""

from __future__ import annotations

import argparse
import json
import math
import random
from datetime import datetime, timezone
from pathlib import Path

from app.catalog import ticket_min
from app.data import Snapshot, UserContext
from app.features import criteria_values, investor_values, startup_values, ticket_values
from app.recommend import for_you

NOW = datetime(2026, 11, 30, 9, 0, tzinfo=timezone.utc)
ROOT = Path(__file__).resolve().parents[2]
FIXTURE = ROOT / "test/recommender/matching_fixture.json"
OUT = ROOT / "backend/evaluation"
K = 10
LIST = 20
SEEDS = 20
SHARE_CAP, SHARE_HALF, TICKET_STRENGTH = 0.6, 2.0, 1.5

# Today's sign-up asks for a minimum and maximum instead of the old band (minimum at least SAR 1,000).
_BAND_TO_RANGE = {
    "Under SAR 100K": (1_000, 100_000),
    "SAR 100K – 500K": (100_000, 500_000),
    "SAR 500K – 1M": (500_000, 1_000_000),
    "SAR 1M – 5M": (1_000_000, 5_000_000),
    "Over SAR 5M": (5_000_000, None),
}


# ---------- frozen rules ----------

def still_needs(doc: dict) -> int:
    """What the open round still needs (SAR): 0 unless funding is ticked."""
    looking = doc.get("lookingFor")
    if not isinstance(looking, list) or "funding" not in looking:
        return 0
    need = doc.get("fundingRequirement") or 0
    raised = doc.get("raisedInRound") or 0
    return max(0, int(need) - int(raised))


def is_raising(doc: dict) -> bool:
    return doc.get("status") != "closed" and still_needs(doc) > 0


def _minimum(investor: dict) -> int | None:
    if investor.get("roundSizeMin") is not None:
        return int(investor["roundSizeMin"])
    return ticket_min(investor.get("ticketSize"))


def money_fits(startup: dict, open_tickets: list[dict], investor: dict) -> bool:
    """Open tickets replace the sign-up amount; the smallest amount must fit into what is still needed."""
    need = still_needs(startup)
    if open_tickets:
        return any(int(t["amountMin"]) <= need for t in open_tickets)
    minimum = _minimum(investor)
    return minimum is None or minimum <= need


def _tokens(values: dict, group: str) -> set[str]:
    return {v for v in values.get(group, []) if v}


def _ticket_parts(startup: dict, t: dict) -> tuple[bool, bool, bool]:
    s, tv = startup_values(startup), ticket_values(t)
    return (int(t["amountMin"]) <= still_needs(startup),
            bool(_tokens(s, "sector") & _tokens(tv, "sector")),
            bool(_tokens(s, "stage") & _tokens(tv, "stage")))


def fits_ticket_exactly(startup: dict, open_tickets: list[dict]) -> bool:
    return is_raising(startup) and any(all(_ticket_parts(startup, t)) for t in open_tickets)


def _grade(investor: dict, open_tickets: list[dict], startup: dict, need_money: bool) -> int:
    if need_money and not money_fits(startup, open_tickets, investor):
        return 0
    s, i = startup_values(startup), criteria_values(investor)
    sector = bool(_tokens(s, "sector") & _tokens(i, "sector"))
    stage = bool(_tokens(s, "stage") & _tokens(i, "stage"))
    parts = [_ticket_parts(startup, t) for t in open_tickets] if is_raising(startup) else []
    if (sector and stage) or any(all(p) for p in parts):
        return 2
    if sector or stage or any(p[0] and (p[1] != p[2]) for p in parts):
        return 1
    return 0


def eligible_for_investor(investor: dict, open_tickets: list[dict], startup: dict) -> bool:
    """What any correct investor list may show, relevant or not: raising and the money fits."""
    return is_raising(startup) and money_fits(startup, open_tickets, investor)


def eligible_for_founder(startup: dict, investor: dict, investor_open_tickets: list[dict]) -> bool:
    return not is_raising(startup) or money_fits(startup, investor_open_tickets, investor)


def grade_for_investor(investor: dict, open_tickets: list[dict], startup: dict) -> int:
    """2 relevant, 1 partly, 0 not. A startup must be raising and the money must fit."""
    if not is_raising(startup):
        return 0
    return _grade(investor, open_tickets, startup, need_money=True)


def grade_for_founder(startup: dict, investor: dict, investor_open_tickets: list[dict]) -> int:
    """The same with roles swapped; no money condition when the startup is not raising."""
    return _grade(investor, investor_open_tickets, startup, need_money=is_raising(startup))


def today_investor(doc: dict) -> dict:
    """The investor as today's sign-up would store them: band -> minimum/maximum, band removed."""
    out = {k: v for k, v in doc.items() if k != "ticketSize"}
    if doc.get("roundSizeMin") is None and doc.get("ticketSize") in _BAND_TO_RANGE:
        lo, hi = _BAND_TO_RANGE[doc["ticketSize"]]
        out["roundSizeMin"] = lo
        out.pop("roundSizeMax", None)
        if hi is not None:
            out["roundSizeMax"] = hi
    return out


# ---------- measures ----------

def precision_at(grades: list[int], k: int) -> float:
    return sum(1 for g in grades[:k] if g >= 2) / k


def _dcg(grades: list[int], k: int) -> float:
    return sum((2 ** g - 1) / math.log2(i + 2) for i, g in enumerate(grades[:k]))


def ndcg_at(grades: list[int], k: int, ideal: list[int] | None = None) -> float:
    best = _dcg(sorted(ideal if ideal is not None else grades, reverse=True), k)
    return _dcg(grades, k) / best if best > 0 else 0.0


def c_kl(target: dict[str, float], mix: dict[str, float], alpha: float = 0.01) -> float:
    """Steck (2018) miscalibration: KL(target || (1-alpha)·mix + alpha·target)."""
    total = 0.0
    for key, p in target.items():
        if p <= 0:
            continue
        q = (1 - alpha) * mix.get(key, 0.0) + alpha * p
        total += p * math.log(p / q)
    return total


def _even(tokens: list[str]) -> dict[str, float]:
    tokens = [t for t in tokens if t]
    return {t: 1 / len(tokens) for t in tokens} if tokens else {}


def _blend(base: dict[str, float], extra: dict[str, float], share: float) -> dict[str, float]:
    keys = set(base) | set(extra)
    return {k: (1 - share) * base.get(k, 0.0) + share * extra.get(k, 0.0) for k in keys}


def investor_target(investor: dict, open_tickets: list[dict]) -> dict[str, float]:
    base = _even(sorted(_tokens(criteria_values(investor), "sector")))
    mixes = [_even(sorted(_tokens(ticket_values(t), "sector"))) for t in open_tickets]
    mixes = [m for m in mixes if m]
    if not mixes or not base:
        return base or (_blend({}, mixes[0], 1.0) if mixes else {})
    weight = TICKET_STRENGTH * len(mixes)
    share = SHARE_CAP * weight / (weight + SHARE_HALF)
    liked = {}
    for m in mixes:
        for k, v in m.items():
            liked[k] = liked.get(k, 0.0) + v / len(mixes)
    return _blend(base, liked, share)


def _main_sector(startup: dict) -> str | None:
    sectors = startup_values(startup).get("sector", [])
    return sectors[0] if sectors else None


def _mean(xs: list[float]) -> float | None:
    return round(sum(xs) / len(xs), 4) if xs else None


# ---------- dataset ----------

def load_dataset(view: str) -> tuple[Snapshot, dict[str, dict], dict[str, list[dict]]]:
    data = json.loads(FIXTURE.read_text())
    startups = {}
    for s in data["startups"]:
        if s["stage"] == "other":  # left out, as the existing tests do
            continue
        doc = {k: v for k, v in s.items() if k != "id" and v is not None}
        startups[s["id"]] = {**doc, "location": "riyadh", "founderId": "f-" + s["id"]}
    investors = {}
    for i in data["investors"]:
        doc = {k: v for k, v in i.items() if k != "id" and v is not None}
        investors[i["id"]] = today_investor(doc) if view == "today" else doc
    open_tickets = [t for t in data["tickets"] if t.get("status") == "open"]
    by_investor: dict[str, list[dict]] = {}
    for t in open_tickets:
        by_investor.setdefault(t["investorId"], []).append(t)
    return Snapshot(startups, investors, open_tickets, {}, NOW), investors, by_investor


# ---------- runs ----------

def list_scores(grades, ideal, mix, target):
    return {
        "p10": precision_at(grades, K),
        "ndcg10": ndcg_at(grades, K, ideal),
        "hit10": 1.0 if any(g >= 2 for g in grades[:K]) else 0.0,
        # An empty list has no sector mix to compare, so it gets no miscalibration value.
        "ckl20": c_kl(target, mix) if target and mix else None,
    }


def _startup_mix(ids, startups):
    mains = [m for m in (_main_sector(startups[i]) for i in ids) if m]
    return {m: mains.count(m) / len(mains) for m in set(mains)} if mains else {}


def _investor_mix(ids, investors):
    mix: dict[str, float] = {}
    for i in ids:
        for k, v in _even(sorted(_tokens(criteria_values(investors[i]), "sector"))).items():
            mix[k] = mix.get(k, 0.0) + v / len(ids)
    return mix


def _baselines(pool, grade_of, ideal, mix_of, target):
    out = {"random": {}, "filter_only": {}}
    runs = []
    for seed in range(SEEDS):
        order = list(pool)
        random.Random(seed).shuffle(order)
        order = order[:LIST]
        runs.append(list_scores([grade_of(x) for x in order], ideal, mix_of(order), target))
    for key in ("p10", "ndcg10", "hit10", "ckl20"):
        vals = [r[key] for r in runs if r[key] is not None]
        out["random"][key] = sum(vals) / len(vals) if vals else None
    order = sorted(pool)[:LIST]
    out["filter_only"] = list_scores([grade_of(x) for x in order], ideal, mix_of(order), target)
    return out


def _summarise(rows: list[dict]) -> dict:
    keys = [k for k in rows[0] if isinstance(rows[0][k], (int, float)) or rows[0][k] is None] if rows else []
    summary = {"users": len(rows)}
    for k in keys:
        summary[k] = _mean([r[k] for r in rows if r.get(k) is not None])
    return summary


def run_investors(snap: Snapshot, investors: dict, tickets_of: dict) -> dict:
    rows, base_rows, shown, raising = [], [], set(), {s for s, d in snap.startups.items() if is_raising(d)}
    for uid, doc in sorted(investors.items()):
        tickets = tickets_of.get(uid, [])
        ctx = UserContext(uid, "investor", {"role": "investor", **doc}, {}, {}, {}, tickets)
        picks = [p.id for p in for_you(ctx, snap, NOW, LIST)]
        passed = {p.id for p in for_you(ctx, snap, NOW, len(snap.startups) + 5)}
        grade_of = lambda sid: grade_for_investor(doc, tickets, snap.startups[sid])
        grades = [grade_of(s) for s in picks]
        catalog = {s: grade_of(s) for s in snap.startups}
        ideal = list(catalog.values())
        relevant = {s for s, g in catalog.items() if g == 2}
        target = investor_target(doc, tickets)
        row = list_scores(grades, ideal, _startup_mix(picks, snap.startups), target)
        row.update({
            "cards": len(picks),
            "empty": 1.0 if not picks else 0.0,
            "short": 1.0 if len(picks) < LIST else 0.0,
            "not_raising": sum(not is_raising(snap.startups[s]) for s in picks) / len(picks) if picks else None,
            "money_wrong": sum(not money_fits(snap.startups[s], tickets, doc) for s in picks if is_raising(snap.startups[s]))
                           / len(picks) if picks else None,
            "relevant_hidden": len(relevant - passed) / len(relevant) if relevant else None,
            "ticket_fit10": (sum(fits_ticket_exactly(snap.startups[s], tickets) for s in picks[:K]) / K) if tickets else None,
            "sectors10": len({_main_sector(snap.startups[s]) for s in picks[:K]}),
        })
        row.update(_feedback(ctx, snap, doc, picks))
        rows.append(row)
        shown.update(picks)
        pool = [s for s in snap.startups if eligible_for_investor(doc, tickets, snap.startups[s])]
        if pool:
            base_rows.append(_baselines(pool, grade_of, ideal, lambda ids: _startup_mix(ids, snap.startups), target))
    summary = _summarise(rows)
    summary["coverage_of_raising"] = round(len(shown & raising) / len(raising), 4) if raising else None
    summary["baselines"] = _baseline_summary(base_rows)
    return summary


def _feedback(ctx: UserContext, snap: Snapshot, doc: dict, picks: list[str]) -> dict:
    # The bookmark goes to a startup in the sector outside the investor's sectors that has the most
    # raising startups, so there are others of that sector that could rise.
    mine = _tokens(criteria_values(doc), "sector")
    counts: dict[str, int] = {}
    for d in snap.startups.values():
        m = _main_sector(d)
        if m and m not in mine and is_raising(d):
            counts[m] = counts.get(m, 0) + 1
    busiest = min(counts, key=lambda m: (-counts[m], m)) if counts else None
    outside = next((s for s in sorted(snap.startups) if is_raising(snap.startups[s])
                    and _main_sector(snap.startups[s]) == busiest), None) if busiest else None
    out: dict = {"bookmark_up": None, "bookmark_gain": None, "dislike_gone": None, "dislike_same_sector_change": None}
    if outside is not None:
        sector = _main_sector(snap.startups[outside])
        before = sum(_main_sector(snap.startups[s]) == sector for s in picks[:K] if s != outside)
        liked = UserContext(ctx.uid, ctx.role, ctx.user_doc, {f"s-{outside}": NOW}, {}, {}, ctx.own_tickets)
        after_ids = [p.id for p in for_you(liked, snap, NOW, LIST)]
        after = sum(_main_sector(snap.startups[s]) == sector for s in after_ids[:K])
        out["bookmark_up"] = 1.0 if after > before else 0.0
        out["bookmark_gain"] = float(after - before)
    if picks:
        top = picks[0]
        sector = _main_sector(snap.startups[top])
        disliked = UserContext(ctx.uid, ctx.role, ctx.user_doc, {}, {f"s-{top}": NOW}, {}, ctx.own_tickets)
        after_ids = [p.id for p in for_you(disliked, snap, NOW, LIST)]
        out["dislike_gone"] = 0.0 if top in after_ids else 1.0
        before = sum(_main_sector(snap.startups[s]) == sector for s in picks[1:K + 1])  # 10 cards on both sides
        after = sum(_main_sector(snap.startups[s]) == sector for s in after_ids[:K])
        out["dislike_same_sector_change"] = float(after - before)
    return out


def run_founders(snap: Snapshot, investors: dict, tickets_of: dict) -> dict:
    groups: dict[str, list[dict]] = {"all": [], "raising": [], "open_not_raising": [], "closed": []}
    base_rows: list[dict] = []
    for sid, startup in sorted(snap.startups.items()):
        ctx = UserContext(f"f-{sid}", "founder", {"role": "founder"}, {}, {}, {sid: startup})
        picks = [p.id for p in for_you(ctx, snap, NOW, LIST)]
        passed = {p.id for p in for_you(ctx, snap, NOW, len(investors) + 5)}
        grade_of = lambda iid: grade_for_founder(startup, investors[iid], tickets_of.get(iid, []))
        grades = [grade_of(i) for i in picks]
        catalog = {i: grade_of(i) for i in investors}
        ideal = list(catalog.values())
        relevant = {i for i, g in catalog.items() if g == 2}
        target = _even(sorted(_tokens(startup_values(startup), "sector")))
        raising = is_raising(startup)
        row = list_scores(grades, ideal, _investor_mix(picks, investors), target)
        row.update({
            "cards": len(picks),
            "empty": 1.0 if not picks else 0.0,
            "short": 1.0 if len(picks) < LIST else 0.0,
            "money_wrong": (sum(not money_fits(startup, tickets_of.get(i, []), investors[i]) for i in picks) / len(picks))
                           if picks and raising else (0.0 if picks else None),
            "relevant_hidden": len(relevant - passed) / len(relevant) if relevant else None,
            "ticket_fit10": (sum(fits_ticket_exactly(startup, tickets_of.get(i, [])) for i in picks[:K]) / K) if raising else None,
        })
        groups["all"].append(row)
        kind = "closed" if startup.get("status") == "closed" else ("raising" if raising else "open_not_raising")
        groups[kind].append(row)
        pool = [i for i in investors if eligible_for_founder(startup, investors[i], tickets_of.get(i, []))]
        if pool:
            base_rows.append(_baselines(pool, grade_of, ideal, lambda ids: _investor_mix(ids, investors), target))
    out = {k: _summarise(v) for k, v in groups.items() if v}
    out["all"]["baselines"] = _baseline_summary(base_rows)
    return out


def _baseline_summary(rows: list[dict]) -> dict:
    out = {}
    for name in ("random", "filter_only"):
        out[name] = {k: _mean([r[name][k] for r in rows if r[name].get(k) is not None])
                     for k in ("p10", "ndcg10", "hit10", "ckl20")}
    return out


# ---------- report ----------

LABELS = [
    ("cards", "Cards per list"), ("empty", "Empty lists (share)"), ("short", "Lists under 20 cards (share)"),
    ("not_raising", "Cards not raising (share)"), ("money_wrong", "Cards whose money doesn't fit (share)"),
    ("relevant_hidden", "Relevant items hidden by the filters (share)"),
    ("p10", "Precision@10"), ("ndcg10", "NDCG@10"), ("hit10", "HitRate@10"), ("ticket_fit10", "Ticket fit@10"),
    ("ckl20", "Miscalibration C_KL@20 (lower is better)"), ("sectors10", "Distinct sectors in top 10"),
    ("coverage_of_raising", "Raising startups shown to someone (share)"),
    ("bookmark_up", "1 bookmark raises its sector in the top 10 (share)"), ("bookmark_gain", "  mean change"),
    ("dislike_gone", "👎 removes the card (share)"), ("dislike_same_sector_change", "  same-sector cards change"),
]


def _fmt(v) -> str:
    return "–" if v is None else (f"{v:.3f}" if isinstance(v, float) else str(v))


def markdown(label: str, view: str, result: dict) -> str:
    lines = [f"# For You evaluation — {label}, investors {view}", "",
             "Dataset: test/recommender/matching_fixture.json (stage 'other' left out; no text, so the text part "
             "of the score is not measured). Relevance comes from stated sectors, stages, tickets and money.", ""]
    sections = [("Investor lists (startups)", result["investors"])] + \
               [(f"Founder lists (investors) — {k}", v) for k, v in result["founders"].items()]
    for title, s in sections:
        lines += [f"## {title} — {s.get('users')} users", "", "| Measure | Value |", "|---|---|"]
        lines += [f"| {name} | {_fmt(s.get(key))} |" for key, name in LABELS if key in s]
        if "baselines" in s:
            b = s["baselines"]
            lines += ["", "| Baseline | P@10 | NDCG@10 | HitRate@10 | C_KL@20 |", "|---|---|---|---|---|"]
            for name in ("random", "filter_only"):
                lines.append(f"| {name} | " + " | ".join(_fmt(b[name][k]) for k in ("p10", "ndcg10", "hit10", "ckl20")) + " |")
        lines.append("")
    return "\n".join(lines)


def evaluate(view: str) -> dict:
    snap, investors, tickets_of = load_dataset(view)
    return {"investors": run_investors(snap, investors, tickets_of),
            "founders": run_founders(snap, investors, tickets_of)}


def compare(a: str, b: str) -> str:
    lines = [f"# For You evaluation — {a} vs {b}", ""]
    for view in ("stored", "today"):
        ra = json.loads((OUT / f"{a}-{view}.json").read_text())
        rb = json.loads((OUT / f"{b}-{view}.json").read_text())
        sections = [("Investor lists", ra["investors"], rb["investors"])] + \
                   [(f"Founder lists — {k}", ra["founders"][k], rb["founders"].get(k, {})) for k in ra["founders"]]
        lines.append(f"## Investors {view}")
        for title, sa, sb in sections:
            lines += ["", f"### {title}", "", f"| Measure | {a} | {b} |", "|---|---|---|"]
            lines += [f"| {name} | {_fmt(sa.get(key))} | {_fmt(sb.get(key))} |" for key, name in LABELS if key in sa or key in sb]
        lines.append("")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--label")
    parser.add_argument("--compare", nargs=2)
    args = parser.parse_args()
    OUT.mkdir(parents=True, exist_ok=True)
    if args.compare:
        text = compare(*args.compare)
        (OUT / "comparison.md").write_text(text)
        print(text)
        return
    for view in ("stored", "today"):
        result = evaluate(view)
        (OUT / f"{args.label}-{view}.json").write_text(json.dumps(result, indent=2, ensure_ascii=False))
        (OUT / f"{args.label}-{view}.md").write_text(markdown(args.label, view, result))
        print(f"wrote {args.label}-{view}")


if __name__ == "__main__":
    main()

"""Amount filters, the ticket bonus and the final top-20 list (design PDF 2.6)."""

from __future__ import annotations

from dataclasses import dataclass

import numpy as np

from .catalog import finite_int, sector_label, stage_label, stored_sector, stored_stage, ticket_min

# Calibration (Steck, "Calibrated Recommendations", RecSys 2018): relevance against
# closeness to the user's sector mix, and the smoothing of the list's mix (0.01, as in the
# paper). The weight is tuned for Start.sa: on real data 0.7 kept the best matches on top
# while showing new interests (0.5 showed too few, 0.9 put weak matches first).
CALIBRATION_WEIGHT = 0.7
CALIBRATION_ALPHA = 0.01
# Values this close count as equal, so ties follow the order given, not rounding noise.
CALIBRATION_TIE = 1e-9

TICKET_FIT_BONUS = 0.3
DEFAULT_LIMIT = 20
EXPLORE_SLOTS = 2


@dataclass
class Pick:
    id: str
    score: float


_int = finite_int


def _strings(raw: object) -> list[str]:
    return [v.strip() for v in raw if isinstance(v, str) and v.strip()] if isinstance(raw, list) else []


def remaining(startup: dict) -> int:
    """What the open round still needs (SAR); 0 when funding isn't ticked or the startup is closed."""
    looking = startup.get("lookingFor")
    if startup.get("status") == "closed" or not isinstance(looking, list) or "funding" not in looking:
        return 0
    left = (_int(startup.get("fundingRequirement")) or 0) - (_int(startup.get("raisedInRound")) or 0)
    return max(0, left)


def is_raising(startup: dict) -> bool:
    """Open, funding ticked and money still needed: only these can take an investment."""
    return remaining(startup) > 0


def _usual_fits(startup: dict, ticket_band: str | None, round_min: int | None) -> bool:
    """The sign-up answer "How much do you usually invest in one startup?" (or, for old accounts,
    the band): its minimum must fit into what the round still needs. The maximum is never checked,
    since an investor can always put in less."""
    minimum = round_min if round_min is not None else ticket_min(ticket_band)
    return minimum is None or minimum <= remaining(startup)


def _sector_labels(startup: dict) -> set[str]:
    labels = set(_strings(startup.get("otherSectors")))
    sector = stored_sector(startup.get("sector"))
    if sector == "other":
        labels.add("Other")
        typed = startup.get("sectorOther")
        if isinstance(typed, str) and typed.strip():
            labels.add(typed.strip())
    elif sector_label(sector):
        labels.add(sector_label(sector))
    return labels


def _amount_fits_ticket(ticket: dict, need: int) -> bool:
    low = _int(ticket.get("amountMin"))
    return low is not None and low <= need


def ticket_fits(startup: dict, tickets: list[dict]) -> bool:
    """Fits one open ticket on all three: its minimum fits what is left, any of the startup's sectors
    is one of the ticket's, and the stage is one of the ticket's."""
    need = remaining(startup)
    if need <= 0:
        return False
    sectors = _sector_labels(startup)
    stage = stage_label(stored_stage(startup.get("stage")))
    for ticket in tickets:
        wanted_sectors = _strings(ticket.get("sectors"))
        wanted_stages = _strings(ticket.get("stages"))
        if (
            _amount_fits_ticket(ticket, need)
            and (not wanted_sectors or any(s in sectors for s in wanted_sectors))
            and (not wanted_stages or stage in wanted_stages)
        ):
            return True
    return False


def ticket_bonus(startup: dict, tickets: list[dict]) -> float:
    return TICKET_FIT_BONUS if ticket_fits(startup, tickets) else 0.0


def amount_fits(startup: dict, tickets: list[dict], ticket_band: str | None, round_min: int | None) -> bool:
    """Open tickets are the investor's current amounts and replace the sign-up answer."""
    if tickets:
        need = remaining(startup)
        return any(_amount_fits_ticket(t, need) for t in tickets)
    return _usual_fits(startup, ticket_band, round_min)


def recommend_best(
    ids: list[str],
    names: list[str],
    main_sectors: list[str | None],
    scores: np.ndarray,
    allowed: np.ndarray,
    bonus: np.ndarray,
    limit: int = DEFAULT_LIMIT,
    explore_slots: int = EXPLORE_SLOTS,
    sectors: np.ndarray | None = None,
    target: np.ndarray | None = None,
) -> list[Pick]:
    """Best score over the tastes a candidate fits; the main places follow the target sector
    mix (calibration) when one is given, else the score order; last places kept for new sectors.

    sectors: one row per candidate over the same sector values as target.
    """
    counts = (allowed & (scores > 0))
    fits = counts.sum(axis=0)
    totals = np.where(counts, scores + bonus, -np.inf).max(axis=0, initial=-np.inf)
    scored = [k for k in range(len(ids)) if fits[k] > 0 and totals[k] > 0]
    scored.sort(key=lambda k: (-totals[k], -fits[k], names[k]))

    places = max(0, limit - explore_slots)
    if target is not None and sectors is not None and float(np.sum(target)) > 0:
        main = _calibrated(scored, totals, sectors, target, places)
    else:
        main = scored[:places]
    taken = set(main)
    rest = [k for k in scored if k not in taken]
    sectors = {main_sectors[k] for k in main}
    picked = list(main)
    for k in rest:
        if len(picked) >= limit:
            break
        if main_sectors[k] not in sectors:
            picked.append(k)
            sectors.add(main_sectors[k])
    for k in rest:
        if len(picked) >= limit:
            break
        if k not in picked:
            picked.append(k)
    return [Pick(ids[k], float(totals[k])) for k in picked]


def _calibrated(order: list[int], totals: np.ndarray, sectors: np.ndarray, target: np.ndarray, places: int) -> list[int]:
    """Steck's greedy calibration after the best match: each later place goes to the candidate
    with the best (1 - w) * score - w * KL(target || mix of the list with it), mix smoothed by
    alpha. Ties (within CALIBRATION_TIE) go to the earliest candidate in order (score, fits, name)."""
    if not order or places <= 0:
        return []
    wanted = target > 0
    rows = sectors[order].astype(float)
    # An item's sectors outside the target do not count when it has some inside it: an
    # investor's list means "sectors I accept", not a mix.
    inside = rows * wanted
    rows = np.where(inside.sum(axis=1, keepdims=True) > 0, inside, rows)
    sums = rows.sum(axis=1, keepdims=True)
    mixes = np.divide(rows, sums, out=np.zeros_like(rows), where=sums > 0)
    scores = totals[order]
    p = target[wanted]

    def closeness(cand: np.ndarray, size: int) -> np.ndarray:
        """KL(target || the list's mix with each candidate added), smoothed."""
        q = (counts + mixes[cand]) / size
        smoothed = (1 - CALIBRATION_ALPHA) * q[:, wanted] + CALIBRATION_ALPHA * p
        return np.sum(p * np.log(p / smoothed), axis=1)

    # The best match in the user's sectors keeps the first place; calibration arranges the rest
    # (the first greedy pick would otherwise go to the largest single interest, however weak its
    # best match). A sectorless item never takes it unless nothing else is in the user's sectors.
    # Among equally good matches, the one closest to the user's interests comes first.
    counts = np.zeros(len(target))
    in_sectors = np.flatnonzero(mixes[:, wanted].sum(axis=1) > 0)
    pool = in_sectors if len(in_sectors) else np.arange(len(order))
    best_score = scores[pool].max()
    tied = pool[scores[pool] >= best_score - CALIBRATION_TIE]
    kl = closeness(tied, 1)
    first = int(tied[int(np.flatnonzero(kl <= kl.min() + CALIBRATION_TIE)[0])])
    chosen: list[int] = [first]
    counts += mixes[first]
    left = [k for k in range(len(order)) if k != first]
    for size in range(2, min(places, len(order)) + 1):
        cand = np.array(left)
        value = (1 - CALIBRATION_WEIGHT) * scores[cand] - CALIBRATION_WEIGHT * closeness(cand, size)
        best = int(cand[int(np.flatnonzero(value >= value.max() - CALIBRATION_TIE)[0])])
        chosen.append(best)
        counts += mixes[best]
        left.remove(best)
    return [order[k] for k in chosen]

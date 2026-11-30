from datetime import datetime, timezone

import numpy as np
import pytest

from app.data import Snapshot, UserContext
from app.embeddings import MODEL_NAME, fingerprint
from app.recommend import for_you, investor_main_sector
from app.vector_store import pack

NOW = datetime(2026, 11, 21, 9, 0, tzinfo=timezone.utc)


def startup(name, sector, stage, model="b2b", **extra):
    return {"name": name, "isPublic": True, "founderId": "someone", "sector": sector, "stage": stage,
            "commerceModel": model, "location": "riyadh", "lookingFor": ["funding"], "fundingRequirement": 1_000_000,
            "raisedInRound": 0, **extra}


def snap(startups=None, investors=None, tickets=None, vectors=None) -> Snapshot:
    return Snapshot(startups or {}, investors or {}, tickets or [], vectors or {}, NOW)


def investor_ctx(user_doc=None, bookmarks=None, dislikes=None, own=None, uid="inv1") -> UserContext:
    return UserContext(uid, "investor", {"role": "investor", **(user_doc or {})}, bookmarks or {}, dislikes or {}, own or {})


FINTECH_SEED = {"preferredSectors": ["Fintech"], "preferredStages": ["Seed"]}


def test_investor_prefers_matching_startup():
    s = snap({"health": startup("MediBook", "healthtech", "series_b", "b2c"), "fin": startup("Payly", "fintech", "seed")})
    picks = for_you(investor_ctx(FINTECH_SEED), s, NOW)
    assert picks[0].id == "fin" and picks[0].score == pytest.approx(1.0)


def test_bookmarked_disliked_private_closed_and_own_are_excluded():
    s = snap({
        "fin": startup("Payly", "fintech", "seed"),
        "saved": startup("Saved", "fintech", "seed"),
        "nope": startup("Nope", "fintech", "seed"),
        "closed": startup("Closed", "fintech", "seed", status="closed"),
        "private": startup("Private", "fintech", "seed", isPublic=False),
        "mine": startup("Mine", "fintech", "seed"),
    })
    ctx = investor_ctx(FINTECH_SEED, bookmarks={"s-saved": NOW}, dislikes={"s-nope": NOW}, own={"mine": {}})
    assert [p.id for p in for_you(ctx, s, NOW)] == ["fin"]


def test_bookmark_to_missing_startup_is_ignored():
    s = snap({"fin": startup("Payly", "fintech", "seed"), "health": startup("MediBook", "healthtech", "seed", "b2c")})
    plain = for_you(investor_ctx(FINTECH_SEED), s, NOW)
    with_gone = for_you(investor_ctx(FINTECH_SEED, bookmarks={"s-gone": NOW}), s, NOW)
    assert [(p.id, p.score) for p in with_gone] == [(p.id, p.score) for p in plain]


def test_new_user_gets_empty_list():
    s = snap({"fin": startup("Payly", "fintech", "seed")})
    assert for_you(investor_ctx(), s, NOW) == []


def test_band_minimum_above_what_is_left_filters_the_startup():
    nearly_done = startup("Late", "fintech", "seed", fundingRequirement=2_000_000, raisedInRound=1_800_000)
    s = snap({"late": nearly_done, "fin": startup("Payly", "fintech", "seed")})
    ctx = investor_ctx({**FINTECH_SEED, "ticketSize": "SAR 500K – 1M"})
    assert [p.id for p in for_you(ctx, s, NOW)] == ["fin"]  # Late has only SAR 200K left


def test_stale_vector_is_ignored():
    bio = {"fullName": "Nora", "bio": "Clinic software investor"}
    fin = startup("Payly", "fintech", "seed", description="Payroll")
    health = startup("MediBook", "healthtech", "seed", "b2c", description="Clinic booking")
    base_vectors = {
        "i-inv1": {"v": pack([1.0] + [0.0] * 383), "model": MODEL_NAME, "fingerprint": fingerprint(bio, "investor")},
        "s-health": {"v": pack([0.6, 0.8] + [0.0] * 382), "model": MODEL_NAME, "fingerprint": fingerprint(health, "startup")},
    }
    stale = {"v": pack([1.0] + [0.0] * 383), "model": MODEL_NAME, "fingerprint": "an older text"}
    with_stale = snap({"fin": fin, "health": health}, {"inv1": bio}, vectors={**base_vectors, "s-fin": stale})
    without = snap({"fin": fin, "health": health}, {"inv1": bio}, vectors=base_vectors)
    a = for_you(investor_ctx(FINTECH_SEED), with_stale, NOW)
    b = for_you(investor_ctx(FINTECH_SEED), without, NOW)
    assert [(p.id, p.score) for p in a] == [(p.id, p.score) for p in b]


def test_open_ticket_adds_the_bonus():
    s = snap({"fin": startup("Payly", "fintech", "seed")},
             tickets=[{"investorId": "inv1", "name": "T1", "status": "open", "amountMin": 100_000, "amountMax": 2_000_000,
                       "sectors": ["Fintech"], "stages": ["Seed"], "createdAt": NOW}])
    picks = for_you(investor_ctx(FINTECH_SEED), s, NOW)
    assert picks[0].id == "fin" and picks[0].score == pytest.approx(1.3)


def test_fresh_tickets_from_the_user_context_replace_the_snapshots():
    ticket = {"investorId": "inv1", "name": "T1", "status": "open", "amountMin": 100_000, "amountMax": 2_000_000,
              "sectors": ["Fintech"], "stages": ["Seed"], "createdAt": NOW}
    s = snap({"fin": startup("Payly", "fintech", "seed")})  # the cached snapshot has not seen the ticket yet
    ctx = investor_ctx(FINTECH_SEED)
    ctx.own_tickets = [ticket]
    picks = for_you(ctx, s, NOW)
    assert picks[0].id == "fin" and picks[0].score == pytest.approx(1.3)
    closed = snap({"fin": startup("Payly", "fintech", "seed")}, tickets=[ticket])  # closed since the snapshot
    ctx.own_tickets = []
    assert for_you(ctx, closed, NOW)[0].score == pytest.approx(1.0)


def test_founder_amount_filter_and_best_taste():
    own = {
        "o1": startup("Mine1", "fintech", "seed", fundingRequirement=2_000_000, raisedInRound=1_500_000),  # 500K left
        "o2": startup("Mine2", "healthtech", "series_a", "b2c", fundingRequirement=3_000_000),
    }
    investors = {
        "big": {"fullName": "Big Ticket", "preferredSectors": ["Fintech"], "preferredStages": ["Seed"], "ticketSize": "SAR 1M – 5M"},
        "ok": {"fullName": "Health Angel", "preferredSectors": ["HealthTech"], "preferredStages": ["Series A"], "ticketSize": "SAR 100K – 500K"},
        "nameless": {"preferredSectors": ["Fintech"], "preferredStages": ["Seed"]},
    }
    ctx = UserContext("f1", "founder", {"role": "founder"}, {}, {}, own)
    picks = for_you(ctx, snap(investors=investors), NOW)
    assert [p.id for p in picks] == ["ok"] and picks[0].score == pytest.approx(1.0)


ANGELS = {
    "fin": {"fullName": "Fintech Angel", "preferredSectors": ["Fintech"], "preferredStages": ["Seed"]},
    "health": {"fullName": "Health Angel", "preferredSectors": ["HealthTech"], "preferredStages": ["Seed"]},
}


def founder_ctx(own) -> UserContext:
    return UserContext("f1", "founder", {"role": "founder"}, {}, {}, own)


def test_founder_closed_startup_is_not_a_base():
    open_one = startup("Payly", "fintech", "seed", founderId="f1")
    closed = startup("MediBook", "healthtech", "seed", "b2c", founderId="f1", status="closed")
    joined_closed = startup("CareHub", "healthtech", "seed", "b2c", memberIds=["f1"], status="closed")
    joined_open = startup("CareHub", "healthtech", "seed", "b2c", memberIds=["f1"])
    only_open = [(p.id, p.score) for p in for_you(founder_ctx({"open": open_one}), snap(investors=ANGELS), NOW)]
    for own in ({"open": open_one, "gone": closed}, {"open": open_one, "joined": joined_closed}):
        picks = for_you(founder_ctx(own), snap(investors=ANGELS), NOW)
        assert picks[0].id == "fin"
        assert [(p.id, p.score) for p in picks] == only_open
    # An open startup joined as a team member is still a base.
    with_joined = for_you(founder_ctx({"open": open_one, "joined": joined_open}), snap(investors=ANGELS), NOW)
    assert dict((p.id, p.score) for p in with_joined)["health"] == pytest.approx(1.0)


HEALTH_TICKET = {"investorId": "rich", "name": "T1", "status": "open", "amountMin": 100_000, "amountMax": 900_000,
                 "sectors": ["HealthTech"], "stages": ["Seed"], "createdAt": NOW}
RICH_HEALTH = {"fullName": "Rich Health", "preferredSectors": ["HealthTech"], "preferredStages": ["Seed"], "roundSizeMin": 9_000_000}


def test_founder_with_only_closed_startups_gets_investors_for_them_without_money_or_bonus():
    closed = startup("MediBook", "healthtech", "seed", "b2c", founderId="f1", status="closed")
    picks = for_you(founder_ctx({"gone": closed}), snap(investors={**ANGELS, "rich": RICH_HEALTH}, tickets=[HEALTH_TICKET]), NOW)
    scores = {p.id: p.score for p in picks}
    assert picks[0].id in ("health", "rich")
    assert scores["rich"] == pytest.approx(scores["health"]) == pytest.approx(1.0)  # no money check, no bonus


def test_founder_open_startup_not_raising_skips_money_and_bonus():
    support = startup("MediBook", "healthtech", "seed", "b2c", founderId="f1", lookingFor=["support"])
    picks = for_you(founder_ctx({"m": support}), snap(investors={"rich": RICH_HEALTH}, tickets=[HEALTH_TICKET]), NOW)
    assert [(p.id, round(p.score, 6)) for p in picks] == [("rich", 1.0)]


def test_founder_investor_allowed_through_a_non_raising_base_keeps_that_bases_score():
    raising = startup("Payly", "fintech", "seed", founderId="f1")  # needs 1M; Rich Health's 9M minimum doesn't fit
    support = startup("MediBook", "healthtech", "seed", "b2c", founderId="f1", lookingFor=["support"])
    picks = for_you(founder_ctx({"r": raising, "m": support}), snap(investors={"rich": RICH_HEALTH}), NOW)
    assert [(p.id, round(p.score, 6)) for p in picks] == [("rich", 1.0)]


def test_investor_sees_only_raising_startups():
    s = snap({"fin": startup("Payly", "fintech", "seed"),
              "helper": startup("Helpa", "fintech", "seed", lookingFor=["support"]),
              "done": startup("Donely", "fintech", "seed", raisedInRound=1_000_000),
              "blank": startup("Blank", "fintech", "seed", fundingRequirement=None, raisedInRound=None)})
    assert [p.id for p in for_you(investor_ctx(FINTECH_SEED), s, NOW)] == ["fin"]


def test_sign_up_amount_is_compared_with_what_is_left_not_the_whole_round():
    s = snap({"big": startup("Bigly", "fintech", "seed", fundingRequirement=5_000_000)})
    usual = {**FINTECH_SEED, "roundSizeMin": 100_000, "roundSizeMax": 500_000}  # today's sign-up answer
    assert [p.id for p in for_you(investor_ctx(usual), s, NOW)] == ["big"]
    assert for_you(investor_ctx({**usual, "roundSizeMin": 6_000_000, "roundSizeMax": 9_000_000}), s, NOW) == []


def test_unparseable_startups_are_never_recommended():
    s = snap({"fin": startup("Payly", "fintech", "seed"), "broken": startup("Broken", "space", "seed"),
              "nowhere": startup("Nowhere", "fintech", "seed", location=None)})
    assert [p.id for p in for_you(investor_ctx(FINTECH_SEED), s, NOW)] == ["fin"]


def test_legacy_values_score_like_the_app():
    s = snap({"legacy": startup("CloudCo", "software_cloud", "mvp", "b2b")})
    ctx = investor_ctx({**FINTECH_SEED, "preferredCommerceModels": ["B2B"]})
    assert for_you(ctx, s, NOW)[0].score == pytest.approx(0.18 / 0.88)  # saas / pre-seed: only the model matches


def test_closed_bookmarks_do_not_shape_the_taste():
    s = snap({"fin": startup("Payly", "fintech", "seed"), "ai": startup("Botly", "ai", "seed"),
              "gone": startup("Gone", "ai", "seed", status="closed")})
    plain = for_you(investor_ctx(FINTECH_SEED), s, NOW)
    with_closed = for_you(investor_ctx(FINTECH_SEED, bookmarks={"s-gone": NOW}), s, NOW)
    assert [(p.id, p.score) for p in with_closed] == [(p.id, p.score) for p in plain]


def test_bad_numbers_and_vectors_do_not_crash():
    fin = startup("Payly", "fintech", "seed", description="Payroll")
    nan = startup("Nanly", "fintech", "seed", fundingRequirement=float("nan"))  # unreadable amount: not raising
    s = snap({"fin": fin, "nan": nan}, vectors={"s-fin": {"v": b"broken", "model": MODEL_NAME,
                                                          "fingerprint": fingerprint(fin, "startup")}})
    assert [p.id for p in for_you(investor_ctx(FINTECH_SEED), s, NOW)] == ["fin"]


def test_malformed_tickets_are_ignored():
    good = [{"investorId": "inv1", "name": "T1", "status": "open", "amountMin": 100_000, "amountMax": 2_000_000,
             "sectors": ["Fintech"], "stages": ["Seed"], "createdAt": NOW}]
    bad = [{"investorId": "inv1", "status": "open", "amountMin": "lots", "amountMax": 2_000_000,  # no name, text amount
            "sectors": ["HealthTech"], "stages": ["Series B"], "createdAt": NOW}]
    s_plain = snap({"fin": startup("Payly", "fintech", "seed")})
    s_bad = snap({"fin": startup("Payly", "fintech", "seed")}, tickets=bad)
    plain = for_you(investor_ctx(FINTECH_SEED), s_plain, NOW)
    assert [(p.id, p.score) for p in for_you(investor_ctx(FINTECH_SEED), s_bad, NOW)] == [(p.id, p.score) for p in plain]
    with_good = for_you(investor_ctx(FINTECH_SEED), snap({"fin": startup("Payly", "fintech", "seed")}, tickets=good), NOW)
    assert with_good[0].score == pytest.approx(1.3)


def test_investor_main_sector_matches_the_app():
    assert investor_main_sector({"preferredSectors": ["Other"], "sectorsOther": "Space tech"}) == "other:spacetech"
    assert investor_main_sector({"preferredSectors": ["Fintech"]}) == "fintech"
    assert investor_main_sector({"preferredSectors": []}) is None and investor_main_sector({}) is None



def test_written_other_matches_the_same_written_sector():
    s = snap({"space": startup("Orbit", "other", "seed", sectorOther="space-tech"),
              "fin": startup("Payly", "fintech", "seed")})
    ctx = investor_ctx({"preferredSectors": ["Other"], "sectorsOther": "Space Tech", "preferredStages": ["Seed"]})
    picks = for_you(ctx, s, NOW)
    assert picks[0].id == "space" and picks[0].score == pytest.approx(1.0)
    assert picks[1].id == "fin" and picks[1].score == pytest.approx(0.29 / 0.70)


def _dataset_snapshot():
    """The dataset copy the app's matching tests use (startups with stage Other left out)."""
    import json
    from pathlib import Path

    fixture = Path(__file__).resolve().parents[2] / "test/recommender/matching_fixture.json"
    data = json.loads(fixture.read_text())
    docs = {}
    for s in data["startups"]:
        if s["stage"] == "other":
            continue
        doc = {k: v for k, v in s.items() if k != "id" and v is not None}
        docs[s["id"]] = {**doc, "location": "riyadh", "founderId": "f-" + s["id"]}
    return snap(docs)


def test_one_bookmark_brings_its_sector_into_the_top_10_and_keeps_the_onboarding_sectors():
    s = _dataset_snapshot()
    prefs = {"preferredSectors": ["HealthTech", "Fintech"], "preferredStages": ["Pre-seed", "Seed"],
             "preferredCommerceModels": ["Business-to-Business (B2B)", "Business-to-Consumer (B2C)"],
             "ticketSize": "SAR 100K – 500K"}
    saas = sorted(k for k, d in s.startups.items() if d["sector"] == "saas" and d.get("isPublic") and d.get("status") != "closed")
    sector = lambda pick: s.startups[pick.id]["sector"]
    before = for_you(investor_ctx(prefs), s, NOW)
    assert all(sector(p) in ("healthtech", "fintech") for p in before[:10])
    after = for_you(investor_ctx(prefs, bookmarks={f"s-{saas[0]}": NOW}), s, NOW)
    top10 = [sector(p) for p in after[:10]]
    assert top10.count("saas") >= 1
    assert sum(x in ("healthtech", "fintech") for x in top10) >= 7


def test_a_startup_ticking_many_sectors_does_not_take_the_top_place():
    prefs = {"preferredSectors": ["Fintech", "HealthTech"], "preferredStages": ["Seed"],
             "preferredCommerceModels": ["Business-to-Business (B2B)"]}
    docs = {f"f{k}": startup(f"Fin {k}", "fintech", "seed") for k in range(6)}
    docs.update({f"h{k}": startup(f"Health {k}", "healthtech", "seed") for k in range(6)})
    docs["wide"] = startup("Wide", "fintech", "seed", otherSectors=[
        "HealthTech", "EdTech", "SaaS", "AI", "Logistics", "Media", "Gaming", "Retail", "Energy"])
    picks = for_you(investor_ctx(prefs), snap(docs), NOW)
    assert [p.id for p in picks].index("wide") >= 12  # it scores below all 12; ticking more sectors must not lift it


def test_a_broad_investor_keeps_its_place_on_a_founders_list():
    own = {"mine": startup("Mine", "fintech", "seed", fundingRequirement=300_000)}
    investors = {"broad": {"fullName": "Broad Angel", "preferredSectors": ["Fintech", "Gaming", "Media", "Sports"],
                           "preferredStages": ["Seed"], "preferredCommerceModels": ["Business-to-Business (B2B)"]}}
    investors.update({f"n{k}": {"fullName": f"Narrow {k}", "preferredSectors": ["Fintech"],
                                "preferredStages": ["Series A"], "preferredCommerceModels": ["Business-to-Business (B2B)"]}
                      for k in range(4)})
    ctx = UserContext("f1", "founder", {"role": "founder"}, {}, {}, own)
    picks = for_you(ctx, snap(investors=investors), NOW)
    assert picks[0].id == "broad"  # the best match: its other sectors are only what it also accepts


def test_a_founders_bookmarked_investor_counts_by_its_main_sector_in_the_mix():
    # A Fintech founder bookmarks an investor whose sectors are HealthTech (main) and EdTech.
    # Like a bookmarked startup on the investor side, only the main sector joins the sector mix,
    # so a HealthTech investor (not an EdTech one, not another Fintech one) takes place 2.
    def inv(name, sector):
        return {"fullName": name, "preferredSectors": [sector], "preferredStages": ["Seed"],
                "preferredCommerceModels": ["B2B"]}
    investors = {
        "f1": inv("Fin One", "Fintech"), "f2": inv("Fin Two", "Fintech"), "f3": inv("Fin Three", "Fintech"),
        "health": inv("Health", "HealthTech"), "edu": inv("Aa Edu", "EdTech"),
        "b": {"fullName": "Bookmarked", "preferredSectors": ["HealthTech", "EdTech"],
              "preferredStages": ["Seed"], "preferredCommerceModels": ["B2B"]},
    }
    own = {"mine": startup("Payly", "fintech", "seed", founderId="f1")}
    ctx = UserContext("f1", "founder", {"role": "founder"}, {"i-b": NOW}, {}, own)
    picks = [p.id for p in for_you(ctx, snap(investors=investors), NOW)]
    assert "b" not in picks
    assert picks[0].startswith("f") and picks[1] == "health"
    assert picks.index("health") < picks.index("edu")

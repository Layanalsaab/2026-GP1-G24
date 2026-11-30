import pytest

from scripts.evaluate import (
    c_kl,
    eligible_for_founder,
    eligible_for_investor,
    list_scores,
    grade_for_founder,
    grade_for_investor,
    is_raising,
    money_fits,
    ndcg_at,
    precision_at,
    still_needs,
    today_investor,
)


def startup(sector="fintech", stage="seed", **extra):
    return {"name": "S", "isPublic": True, "sector": sector, "stage": stage, "commerceModel": "b2b",
            "location": "riyadh", "founderId": "f", "lookingFor": ["funding"],
            "fundingRequirement": 2_000_000, "raisedInRound": 1_400_000, **extra}


def ticket(minimum, maximum=10_000_000, sectors=("Fintech",), stages=("Seed",)):
    return {"investorId": "i", "name": "T", "amountMin": minimum, "amountMax": maximum,
            "sectors": list(sectors), "stages": list(stages), "status": "open"}


FINTECH_SEED = {"preferredSectors": ["Fintech"], "preferredStages": ["Seed"]}


def test_still_needs_and_raising():
    s = startup()
    assert still_needs(s) == 600_000 and is_raising(s)
    assert not is_raising(startup(status="closed"))
    assert still_needs(startup(lookingFor=["support"])) == 0 and not is_raising(startup(lookingFor=["support"]))
    bare = {k: v for k, v in startup().items() if k not in ("fundingRequirement", "raisedInRound")}
    assert still_needs(bare) == 0 and not is_raising(bare)
    assert still_needs(startup(raisedInRound=2_000_000)) == 0


def test_money_rule_compares_the_minimum_with_what_is_still_needed():
    s = startup()  # still needs 600K
    assert money_fits(s, [], {"roundSizeMin": 100_000, "roundSizeMax": 500_000})
    assert not money_fits(s, [], {"roundSizeMin": 1_000_000})
    assert money_fits(s, [], {})
    assert not money_fits(s, [], {"ticketSize": "SAR 1M – 5M"})
    assert money_fits(s, [], {"ticketSize": "SAR 100K – 500K"})
    assert not money_fits(s, [ticket(1_000_000)], {"roundSizeMin": 100_000})  # open tickets replace the sign-up amount
    assert money_fits(s, [ticket(1_000_000), ticket(200_000)], {"roundSizeMin": 5_000_000})
    assert money_fits(s, [], {"roundSizeMin": 600_000})  # equal fits


def test_grades():
    s = startup()
    assert grade_for_investor({"preferredSectors": ["HealthTech"], "preferredStages": ["Series A"]}, [ticket(200_000)], s) == 2
    assert grade_for_investor(FINTECH_SEED, [], s) == 2
    assert grade_for_investor({"preferredSectors": ["Fintech"], "preferredStages": ["Series A"]}, [], s) == 1
    near = ticket(200_000, sectors=("Fintech",), stages=("Series A",))
    assert grade_for_investor({"preferredSectors": ["HealthTech"], "preferredStages": ["Series B"]}, [near], s) == 1
    assert grade_for_investor(FINTECH_SEED, [], startup(lookingFor=["support"])) == 0
    assert grade_for_investor({**FINTECH_SEED, "roundSizeMin": 1_000_000}, [], s) == 0


def test_founder_grades_skip_money_when_the_startup_is_not_raising():
    rich = {**FINTECH_SEED, "roundSizeMin": 5_000_000}
    assert grade_for_founder(startup(), rich, []) == 0
    assert grade_for_founder(startup(lookingFor=["support"]), rich, []) == 2
    assert grade_for_founder(startup(status="closed"), rich, []) == 2
    assert grade_for_founder(startup(), {"preferredSectors": ["HealthTech"], "preferredStages": ["Seed"]}, []) == 1


def test_metrics():
    assert precision_at([2, 0, 2, 1], 4) == 0.5
    assert precision_at([2], 10) == pytest.approx(0.1)
    assert ndcg_at([2, 2, 0], 3) == pytest.approx(1.0)
    assert ndcg_at([0, 2], 2) < 1
    assert ndcg_at([2, 2, 0], 3, ideal=[2, 2, 2]) < 1
    assert ndcg_at([0, 0], 2) == 0.0
    assert c_kl({"a": 1.0}, {"a": 1.0}) == pytest.approx(0.0)
    assert c_kl({"a": 0.5, "b": 0.5}, {"a": 1.0}) > 0


def test_an_empty_list_has_no_miscalibration_value():
    assert list_scores([], [2, 1], {}, {"fintech": 1.0})["ckl20"] is None
    assert list_scores([2], [2], {"fintech": 1.0}, {"fintech": 1.0})["ckl20"] == pytest.approx(0.0)


def test_eligible_items_ignore_relevance():
    healthtech_only = {"preferredSectors": ["HealthTech"], "preferredStages": ["Series B"]}
    assert eligible_for_investor(healthtech_only, [], startup())  # raising and money fits, though not relevant
    assert not eligible_for_investor(healthtech_only, [], startup(lookingFor=["support"]))
    assert eligible_for_founder(startup(lookingFor=["support"]), {"roundSizeMin": 9_000_000}, [])
    assert not eligible_for_founder(startup(), {"roundSizeMin": 9_000_000}, [])


def test_today_view_turns_the_old_band_into_a_minimum_and_maximum():
    a = today_investor({"preferredSectors": ["Fintech"], "ticketSize": "SAR 100K – 500K"})
    assert "ticketSize" not in a and a["roundSizeMin"] == 100_000 and a["roundSizeMax"] == 500_000
    b = today_investor({"ticketSize": "Over SAR 5M"})
    assert b["roundSizeMin"] == 5_000_000 and "roundSizeMax" not in b
    c = today_investor({"ticketSize": "Under SAR 100K"})
    assert c["roundSizeMin"] == 1_000 and c["roundSizeMax"] == 100_000
    kept = today_investor({"ticketSize": "SAR 100K – 500K", "roundSizeMin": 3_750_000, "roundSizeMax": 15_000_000})
    assert kept["roundSizeMin"] == 3_750_000 and kept["roundSizeMax"] == 15_000_000 and "ticketSize" not in kept

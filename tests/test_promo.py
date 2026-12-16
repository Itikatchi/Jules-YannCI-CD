import pytest

from app.pricing import QuoteError, apply_promo, compute_quote


def test_devis_inchange():
    q = compute_quote("team", 12, billing="yearly")
    qr = apply_promo(q, "")
    assert qr.yearly_total == q.yearly_total


def test_devis_promo_lancement10():
    q = compute_quote("team", 12, billing="yearly")
    qr = apply_promo(q, "LANCEMENT10")
    assert qr.yearly_total == 810.0


def test_devis_promo_lancement10_space():
    q = compute_quote("team", 12, billing="yearly")
    qr = apply_promo(q, " LANCEMENT10 ")
    assert qr.yearly_total == 810.0


def test_devis_promo_partenaire20():
    q = compute_quote("enterprise", 25, billing="yearly")
    qr = apply_promo(q, "PARTENAIRE20")
    assert qr.yearly_total == 1260.0


@pytest.mark.parametrize(
    "plan, seats, billing, code",
    [
        ("team", 12, "yearly", "NOEL50"),
        ("team", 12, "monthly", "LANCEMENT10"),
        ("starter", 10, "yearly", "PARTENAIRE20"),
        ("team", 3, "yearly", "LANCEMENT10"),
    ],
)
def test_promo_invalide(plan, seats, billing, code):
    with pytest.raises(QuoteError):
        apply_promo(compute_quote(plan, seats, billing), code)

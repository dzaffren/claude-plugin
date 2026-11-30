import pytest

from invoice_api import payments


def test_payments_for_no_invoices_makes_no_query(fake_db):
    assert payments.payments_for([]) == []
    assert fake_db.calls == []


def test_payments_for_asks_once_for_all_the_invoices(fake_db):
    fake_db.results = [[{"id": "P-1042", "invoice_id": 7, "amount": 30000, "refunded": 0}]]
    assert payments.payments_for((7, 8)) == [{"id": "P-1042", "invoice_id": 7, "amount": 30000, "refunded": 0}]
    assert fake_db.calls[0][1] == ([7, 8],)


def test_record_payment_adds_the_payment(fake_db):
    fake_db.results = [1]
    payments.record_payment("P-1042", 7, 30000)
    assert fake_db.calls[0][1] == ("P-1042", 7, 30000)


@pytest.mark.parametrize("amount", [0, -100, 1.5, True])
def test_record_payment_turns_away_an_amount_that_is_not_whole_pence_above_zero(fake_db, amount):
    with pytest.raises(ValueError):
        payments.record_payment("P-1042", 7, amount)
    assert fake_db.calls == []


def test_record_payment_turns_away_a_second_payment(fake_db):
    fake_db.results = [0]
    with pytest.raises(ValueError, match="already has a payment"):
        payments.record_payment("P-1043", 7, 100)


def test_refund_invoice_returns_the_refund_s_id(fake_db):
    fake_db.results = [[{"id": 31}]]
    assert payments.refund_invoice(7, 15000) == 31
    assert fake_db.calls[0][1] == {"invoice_id": 7, "amount": 15000}


@pytest.mark.parametrize("amount", [0, -100, 1.5, True])
def test_refund_invoice_turns_away_an_amount_that_is_not_whole_pence_above_zero(fake_db, amount):
    with pytest.raises(ValueError):
        payments.refund_invoice(7, amount)
    assert fake_db.calls == []


def test_refund_invoice_turns_away_more_than_is_left(fake_db):
    fake_db.results = [[]]
    with pytest.raises(ValueError, match="less than 15000 pence left"):
        payments.refund_invoice(7, 15000)


def test_move_payment_moves_it(fake_db):
    fake_db.results = [1]
    payments.move_payment("P-1042", 8)
    assert fake_db.calls[0][1] == (8, "P-1042", 8)


def test_move_payment_says_when_it_cannot_move(fake_db):
    fake_db.results = [0]
    with pytest.raises(ValueError, match="P-1042"):
        payments.move_payment("P-1042", 8)

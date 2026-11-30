import pytest

from invoice_api import status


def test_can_move_follows_the_moves():
    assert status.can_move("draft", "issued")
    assert status.can_move("issued", "paid")
    assert not status.can_move("paid", "issued")
    assert not status.can_move("void", "paid")


def test_set_status_moves_the_invoice_from_the_statuses_that_allow_it(fake_db):
    fake_db.results = [1]
    status.set_status(7, "void")
    assert fake_db.calls[0][1] == ("void", 7, ["draft", "issued"])


def test_set_status_turns_away_an_unknown_status(fake_db):
    with pytest.raises(ValueError):
        status.set_status(7, "lost")
    assert fake_db.calls == []


def test_set_status_says_when_the_invoice_cannot_move(fake_db):
    fake_db.results = [0]
    with pytest.raises(LookupError):
        status.set_status(7, "paid")

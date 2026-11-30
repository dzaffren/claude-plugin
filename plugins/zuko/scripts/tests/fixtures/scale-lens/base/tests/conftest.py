import pytest

from invoice_api import create_app, db


class FakeDb:
    """Stands in for db.run. A test puts the result of each query in results, in order."""

    def __init__(self):
        self.results = []
        self.calls = []

    def run(self, sql, params=()):
        self.calls.append((sql, params))
        return self.results.pop(0)


@pytest.fixture
def fake_db(monkeypatch):
    fake = FakeDb()
    monkeypatch.setattr(db, "run", fake.run)
    return fake


@pytest.fixture
def client():
    return create_app().test_client()

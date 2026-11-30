"""Adds one customer from the old billing system. One person runs it by hand:

    uv run python -m legacy.import ACME-01 "Acme Ltd"
"""
import sys

from invoice_api import db


def main(code, name):
    db.run("INSERT INTO customers (code, name) VALUES (%s, %s)", (code, name))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])

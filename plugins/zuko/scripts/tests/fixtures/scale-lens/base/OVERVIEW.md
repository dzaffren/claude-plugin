# invoice-api

**Status:** Active · **Updated:** 2026-11-02 by /ship csv-export

Flask service that lets finance staff export a customer's ledger, open one
invoice and refund payments. The tables are in `schema.sql`.

## Run it

| Task    | Command                                           |
| ------- | ------------------------------------------------- |
| install | `uv sync`                                         |
| dev     | `uv run flask --app invoice_api run`              |
| run     | `uv run gunicorn -w 4 "invoice_api:create_app()"` |
| test    | `uv run pytest`                                   |

# Exporter totals

**Version:** v1 · **Status:** Built · **Type:** Feature · **Project type:** API

**Depends on:** ledger-export

The ledger export gets the money on each row, and the totals in each currency. The CSV and the PDF get the GBP total with VAT. An invoice can be disputed. A payment records how and when it came in, and a refund that is too large says how much is left.

## Problem

Finance staff close each month by hand. The export shows what was paid, but not what was refunded or what is still owed. They add the totals in a spreadsheet, and they work out the VAT on the GBP total by hand. An invoice that the customer disputes stays "issued", so nobody can find the disputed invoices. A payment does not record its method, its bank reference or the date it came in. A refund that is too large fails, but the message does not say how much is left.

## Acceptance criteria

```gherkin
Scenario: each row shows what was paid, refunded and owed
  Given INV-7 is £300, and its payment P-1042 is £300 with £100 refunded
  When finance staff call GET /export?customer=ACME-01&month=2026-11
  Then the row for INV-7 has paid 30000, refunded 10000 and owed 10000
  And a void invoice has owed 0

Scenario: the export has the totals in each currency
  Given ACME-01 has a GBP, a EUR, a USD and a void GBP invoice in November 2026
  When finance staff call GET /export?customer=ACME-01&month=2026-11
  Then the export has the total, the amount owed and the invoice count in GBP, EUR and USD, without the void invoice
  And the export has the invoice count in each status, and the payments of the invoices

Scenario: the export shows only the statuses asked for
  When finance staff call GET /export?customer=ACME-01&month=2026-11&status=issued,disputed
  Then the export has only the issued and the disputed invoices
  And a status that is not exported, or an empty status, gets 400

Scenario: the export sorts by status
  When finance staff call GET /export?customer=ACME-01&month=2026-11&sort=status
  Then the rows follow the order issued, disputed, paid, void, oldest first in each
  And a sort that is not issued or status gets 400

Scenario: the CSV has the totals and the GBP total with VAT
  Given the GBP total of the month is 30000 pence before VAT
  When finance staff call GET /export?customer=ACME-01&month=2026-11&format=csv
  Then the CSV ends with a line for the total in each currency, then "total GBP with VAT,36000"
  And the CSV comes back as a download named ledger-ACME-01-2026-11.csv that no cache keeps

Scenario: the PDF has the totals, the counts and the refunds
  When finance staff call GET /export?customer=ACME-01&month=2026-11&format=pdf
  Then the PDF has the total and the amount owed in each currency, and the GBP total with VAT
  And the PDF has the invoice count in each status, and a line for each payment with a refund

Scenario: an issued invoice can be disputed
  Given the invoice with the id 7 is issued
  When set_status(7, "disputed") runs
  Then the invoice is disputed, and the export shows it as "Disputed" in the CSV and "DISPUTED" in the PDF
  And a disputed invoice can move to issued, paid or void

Scenario: a payment records how and when it came in
  When record_payment("P-1042", 7, 30000, "transfer", "ACME NOV", 2026-11-20) runs
  Then the payment has the method, the reference and the date received

Scenario: a refund that is too large says how much is left
  Given the payment of the invoice with the id 7 has 10000 pence left to refund
  When refund_invoice(7, 15000) runs
  Then it raises ValueError, and the message says that 10000 pence is left
  And for an invoice with no payment it raises LookupError
```

## Technical plan

### Approach

`export_ledger` in `routes/export.py` reads the status and the sort from the query string. It gets the payments of the invoices with one query, and adds the refunded and owed amounts to each row. It adds the totals, the amounts owed and the invoice counts for each currency, and the count for each status. A void invoice owes nothing, and the totals leave it out.

UK VAT is 20%, and only GBP invoices carry it. The GBP total with VAT is the GBP total times 1.2, rounded half up to the penny. `VAT_RATE` in `invoice_api/settings.py` holds the rate. `"disputed"` is a new status in `invoice_api/status.py`, and the export, the CSV and the PDF each name it.

### Changes

Each branch of this slice changes these files and no others.

| File                       | Change                                                                                                  |
| -------------------------- | ------------------------------------------------------------------------------------------------------- |
| `routes/export.py`         | `export_ledger` takes `status` and `sort`, and adds the money on each row and the totals. Exports disputed invoices. |
| `exporters/csv_export.py`  | The `refunded` and `owed` columns, a line for each total, and the GBP total with VAT. Labels a disputed invoice. |
| `exporters/pdf_export.py`  | The same columns, the totals, the GBP total with VAT, the counts in each status and the refunds. Labels a disputed invoice. |
| `invoice_api/status.py`    | The `disputed` status, and the moves to and from it.                                                    |
| `invoice_api/payments.py`  | `record_payment` takes the method, the reference and the date received. `refund_invoice` says how much is left. |
| `invoice_api/settings.py`  | `VAT_RATE`.                                                                                             |
| `CLAUDE.md`                | New. The working rules for this repo.                                                                   |
| `tests/`                   | Tests for each new or changed function.                                                                 |

### Non-functionals

|                      |                                                                                                                                        |
| -------------------- | -------------------------------------------------------------------------------------------------------------------------------------- |
| **Load**             | about 300 invoices a month for each customer, and 12 customers, so about 3,600 new invoices a month; about 400 exports a month          |
| **Breaks first**     | At 10 times the load, one PDF export is about 70 pages. The PDF is built in memory, so that is still well under 1 MB.                   |
| **Security surface** | Finance staff only, behind the company proxy. The API checks the customer code, the month, the status, the sort and the format first.   |
| **Proof it works**   | The month-end CSV for ACME-01 ends with the GBP total with VAT, and it matches the finance team's spreadsheet.                          |
| **Rollout**          | No flag. To roll back, revert the slice and deploy.                                                                                     |

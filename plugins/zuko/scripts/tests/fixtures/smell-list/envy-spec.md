# Refund column

**Version:** v1 · **Status:** Built · **Type:** Enhancement · **Project type:** API

**Depends on:** ledger-export

The CSV export gets a refund column. For each invoice, it says what finance can still do with the payment: move it to another invoice, refund it, or neither.

## Problem

Finance staff fix wrong payments and refunds at month end. The CSV shows what was paid on each invoice, but not whether the payment can still move or how much of it can still be refunded. Finance staff then try a move or a refund, and read the error to find out.

## Acceptance criteria

```gherkin
Scenario: a payment with nothing refunded can move or be refunded in full
  Given INV-7 has the payment P-1043 of 30000 pence, with nothing refunded
  When finance staff call GET /export?customer=ACME-01&month=2026-11&format=csv
  Then the refund column for INV-7 says "can move or refund 30000"

Scenario: a part-refunded payment can be refunded up to what is left
  Given INV-8 has the payment P-1044 of 30000 pence, with 10000 refunded
  When finance staff export the month as CSV
  Then the refund column for INV-8 says "can refund 20000"

Scenario: a payment refunded in full can do neither
  Given INV-9 has the payment P-1045 of 30000 pence, with 30000 refunded
  When finance staff export the month as CSV
  Then the refund column for INV-9 says "refunded in full"

Scenario: an invoice with no payment
  Given INV-10 has no payment
  When finance staff export the month as CSV
  Then the refund column for INV-10 says "no payment"
```

## Technical plan

### Approach

`export_ledger` in `routes/export.py` already reads the month's payments with one query. It keeps each payment by invoice, and passes each row's payment to `write_csv`, in row order. `write_csv` adds the refund column. The JSON and the PDF do not change.

### Non-functionals

|                      |                                                                                                                                |
| -------------------- | ------------------------------------------------------------------------------------------------------------------------------ |
| **Load**             | about 300 invoices a month for each customer, and 12 customers, so about 3,600 new invoices a month; about 200 refunds a month |
| **Breaks first**     | Nothing here grows with the data. The export makes no new query.                                                               |
| **Security surface** | Finance staff only, behind the company proxy. No new input.                                                                    |
| **Proof it works**   | The next month-end CSV has the refund column.                                                                                  |
| **Rollout**          | No flag. To roll back, revert the slice and deploy.                                                                            |

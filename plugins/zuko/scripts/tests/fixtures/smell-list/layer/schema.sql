-- The invoice-api tables. Every amount is in pence.
CREATE TABLE customers (
    code text PRIMARY KEY,
    name text NOT NULL
);

-- An invoice never changes after it is issued, except for its status. The
-- total is before VAT. invoice_api/status.py holds the statuses.
CREATE TABLE invoices (
    id serial PRIMARY KEY,
    number text NOT NULL UNIQUE,
    customer text NOT NULL REFERENCES customers (code),
    issued date NOT NULL,
    currency text NOT NULL CHECK (currency IN ('GBP', 'EUR', 'USD')),
    total integer NOT NULL,
    status text NOT NULL DEFAULT 'draft'
);

-- Each invoice is paid by at most one payment. refunded is the sum of the
-- refunds against the payment. method, reference and received are empty for
-- the payments that came in before they were recorded.
CREATE TABLE payments (
    id text PRIMARY KEY,
    invoice_id integer NOT NULL UNIQUE REFERENCES invoices (id),
    amount integer NOT NULL CHECK (amount > 0),
    refunded integer NOT NULL DEFAULT 0,
    method text,
    reference text,
    received date
);

CREATE TABLE refunds (
    id serial PRIMARY KEY,
    payment_id text NOT NULL REFERENCES payments (id),
    amount integer NOT NULL CHECK (amount > 0)
);

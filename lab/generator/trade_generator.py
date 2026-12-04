#!/usr/bin/env python3
"""Simulates a live securities trade feed against public.trades.

Every event is its own transaction, so the CCD trigger writes exactly one
diary row (public.trades_ccd) per change. Connection settings come from the
standard PG* environment variables (PGHOST, PGPORT, PGDATABASE, PGUSER,
PGPASSWORD). There are no secrets in this file.
"""
import argparse
import random
import signal
import threading
import time
import uuid
from collections import Counter
from datetime import date, timedelta

import psycopg

# Illustrative instruments: ISIN -> (currency, rough price). Not market data.
INSTRUMENTS = {
    "GB00B03MLX29": ("EUR", 27.0),
    "US0378331005": ("USD", 190.0),
    "DE0007164600": ("EUR", 180.0),
    "NL0010273215": ("EUR", 700.0),
    "FR0000120271": ("EUR", 60.0),
    "CH0012005267": ("CHF", 90.0),
    "GB0005405286": ("GBP", 7.0),
    "PLPKO0000016": ("PLN", 60.0),
}
ACCOUNTS = [f"ACC-{n}" for n in range(1001, 1021)]
COUNTERPARTIES = ["CP-BARCLAYS", "CP-JPMORGAN", "CP-GOLDMAN", "CP-UBS",
                  "CP-DEUTSCHE", "CP-BNP", "CP-CITI"]
QUANTITIES = [100, 250, 500, 1000, 2500, 5000, 10000]


def add_business_days(d, n):
    while n:
        d += timedelta(days=1)
        if d.weekday() < 5:
            n -= 1
    return d


def do_insert(conn):
    isin, (currency, base) = random.choice(list(INSTRUMENTS.items()))
    today = date.today()
    conn.execute(
        """INSERT INTO trades (trade_id, isin, side, quantity, price, currency,
                               account_id, counterparty, trade_date,
                               settlement_date, status)
           VALUES (%s, %s, %s, %s, %s, %s, %s, %s, %s, %s, 'NEW')""",
        (f"T{uuid.uuid4().hex[:10].upper()}", isin,
         random.choice(["BUY", "SELL"]), random.choice(QUANTITIES),
         round(base * random.uniform(0.97, 1.03), 4), currency,
         random.choice(ACCOUNTS), random.choice(COUNTERPARTIES),
         today, add_business_days(today, 2)),
    )
    return "I"


def do_update(conn):
    row = conn.execute(
        """SELECT trade_id, status, quantity, price FROM trades
           WHERE status IN ('NEW', 'MATCHED') ORDER BY random() LIMIT 1"""
    ).fetchone()
    if row is None:
        return None
    trade_id, status, qty, price = row
    if random.random() < 0.15:  # amendment: status stays, numbers change
        conn.execute(
            """UPDATE trades SET quantity = %s, price = %s, updated_at = now()
               WHERE trade_id = %s""",
            (max(1, int(qty * random.uniform(0.8, 1.0))),
             round(float(price) * random.uniform(0.995, 1.005), 4), trade_id),
        )
    else:  # lifecycle step
        happy = "MATCHED" if status == "NEW" else "SETTLED"
        new_status = happy if random.random() < 0.85 else "FAILED"
        conn.execute(
            "UPDATE trades SET status = %s, updated_at = now() WHERE trade_id = %s",
            (new_status, trade_id),
        )
    return "U"


def do_delete(conn):
    row = conn.execute(
        "SELECT trade_id FROM trades ORDER BY random() LIMIT 1"
    ).fetchone()
    if row is None:
        return None
    conn.execute("DELETE FROM trades WHERE trade_id = %s", (row[0],))
    return "D"


def main():
    p = argparse.ArgumentParser(description="Simulated trade feed")
    p.add_argument("--rate", type=float, default=2.0,
                   help="average events per second (default 2, max 50)")
    p.add_argument("--duration", type=int, default=0,
                   help="stop after N seconds (default 0 = until Ctrl+C)")
    p.add_argument("--seed", type=int, default=None,
                   help="fixed random seed for repeatable runs")
    args = p.parse_args()
    if not 0 < args.rate <= 50:
        p.error("--rate must be between 0 and 50")
    if args.seed is not None:
        random.seed(args.seed)

    stop = threading.Event()
    signal.signal(signal.SIGINT, lambda *_: stop.set())
    signal.signal(signal.SIGTERM, lambda *_: stop.set())

    counts = Counter()
    started = last_report = time.monotonic()
    with psycopg.connect(autocommit=True) as conn:
        while not stop.is_set():
            if args.duration and time.monotonic() - started >= args.duration:
                break
            roll = random.random()
            if roll < 0.55:
                op = do_insert(conn)
            elif roll < 0.90:
                op = do_update(conn)
            else:
                op = do_delete(conn)
            if op is None:  # nothing to update or delete yet
                op = do_insert(conn)
            counts[op] += 1

            if time.monotonic() - last_report >= 5:
                print(f"{time.strftime('%H:%M:%S')}  "
                      f"I={counts['I']} U={counts['U']} D={counts['D']}",
                      flush=True)
                last_report = time.monotonic()
            stop.wait(random.expovariate(args.rate))

    total = sum(counts.values())
    print(f"Done: I={counts['I']} U={counts['U']} D={counts['D']} "
          f"({total} events in {time.monotonic() - started:.0f}s)")


if __name__ == "__main__":
    main()

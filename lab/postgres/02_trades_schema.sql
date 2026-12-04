-- Live table: the current state of each trade
CREATE TABLE IF NOT EXISTS public.trades (
  trade_id         TEXT PRIMARY KEY,
  isin             TEXT          NOT NULL,
  side             TEXT          NOT NULL CHECK (side IN ('BUY','SELL')),
  quantity         BIGINT        NOT NULL CHECK (quantity > 0),
  price            NUMERIC(18,6) NOT NULL,
  currency         CHAR(3)       NOT NULL,
  account_id       TEXT          NOT NULL,
  counterparty     TEXT          NOT NULL,
  trade_date       DATE          NOT NULL,
  settlement_date  DATE          NOT NULL,
  status           TEXT          NOT NULL
                   CHECK (status IN ('NEW','MATCHED','SETTLED','FAILED')),
  updated_at       TIMESTAMPTZ   NOT NULL DEFAULT now()
);

-- Diary table (CCD-style): one new row per change
CREATE TABLE IF NOT EXISTS public.trades_ccd (
  commit_seq       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  op               CHAR(1)       NOT NULL CHECK (op IN ('I','U','D')),
  change_ts        TIMESTAMPTZ   NOT NULL DEFAULT clock_timestamp(),
  trade_id         TEXT          NOT NULL,
  isin             TEXT,
  side             TEXT,
  quantity         BIGINT,
  price            NUMERIC(18,6),
  currency         CHAR(3),
  account_id       TEXT,
  counterparty     TEXT,
  trade_date       DATE,
  settlement_date  DATE,
  status           TEXT,
  updated_at       TIMESTAMPTZ
);

-- The rule: copy every change into the diary
CREATE OR REPLACE FUNCTION public.trades_to_ccd() RETURNS trigger AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    INSERT INTO public.trades_ccd
      (op, trade_id, isin, side, quantity, price, currency, account_id,
       counterparty, trade_date, settlement_date, status, updated_at)
    VALUES
      ('D', OLD.trade_id, OLD.isin, OLD.side, OLD.quantity, OLD.price, OLD.currency,
       OLD.account_id, OLD.counterparty, OLD.trade_date, OLD.settlement_date,
       OLD.status, OLD.updated_at);
    RETURN OLD;
  ELSE
    INSERT INTO public.trades_ccd
      (op, trade_id, isin, side, quantity, price, currency, account_id,
       counterparty, trade_date, settlement_date, status, updated_at)
    VALUES
      (CASE TG_OP WHEN 'INSERT' THEN 'I' ELSE 'U' END,
       NEW.trade_id, NEW.isin, NEW.side, NEW.quantity, NEW.price, NEW.currency,
       NEW.account_id, NEW.counterparty, NEW.trade_date, NEW.settlement_date,
       NEW.status, NEW.updated_at);
    RETURN NEW;
  END IF;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_trades_ccd ON public.trades;
CREATE TRIGGER trg_trades_ccd
  AFTER INSERT OR UPDATE OR DELETE ON public.trades
  FOR EACH ROW EXECUTE FUNCTION public.trades_to_ccd();
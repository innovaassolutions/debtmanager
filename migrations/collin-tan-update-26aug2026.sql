-- Collin Tan Data Update — Advance Report 26 Aug 2026
-- Source: Collin_Advance_Report_26Aug2026.pdf (period 24 Mar – 26 Aug 2026)
-- Run this in Supabase SQL Editor AFTER collin-tan-data.sql
--
-- Adds to the existing "Ongoing cash advances" loan:
--   - 16 advances totalling S$23,700.00
--   - 5 email account expenses totalling S$1,795.00 (Saidi Canada / Black Sea)
--   - Black Sea commission S$776.00
--   - 1 repayment of S$6,730.83 paid to Collin on 26 May 2026
-- Net effect on balance: +S$19,540.17
--
-- STATUS: ALREADY APPLIED to production via the Supabase REST API on 6 Sep 2026.
-- Verified: balance went from S$27,644.00 to S$47,184.17 (exactly +S$19,540.17).
-- Kept for the record; the idempotency guard below makes a re-run a no-op.

DO $$
DECLARE
  v_user_id uuid := 'e6b9dab8-147d-4727-83a8-edba4ac90955';
  v_loan_cash_id uuid;
BEGIN

  -- Find the existing cash advances loan for Collin Tan
  SELECT l.id INTO v_loan_cash_id
  FROM loans l
  JOIN creditors c ON c.id = l.creditor_id
  WHERE c.user_id = v_user_id
    AND c.name = 'Collin Tan'
    AND l.notes LIKE 'Ongoing cash advances%';

  IF v_loan_cash_id IS NULL THEN
    RAISE EXCEPTION 'Collin Tan cash advances loan not found. Run collin-tan-data.sql first.';
  END IF;

  -- Idempotency guard: skip if this update has already been applied
  IF EXISTS (
    SELECT 1 FROM payments
    WHERE loan_id = v_loan_cash_id AND amount = 6730.83 AND payment_date = '2026-05-26'
  ) THEN
    RAISE NOTICE 'Collin Tan 26 Aug 2026 update already applied. Skipping.';
    RETURN;
  END IF;

  -- ============================================
  -- Advances 24 Mar – 26 Aug 2026 (S$23,700.00)
  -- ============================================
  INSERT INTO disbursements (user_id, loan_id, amount, disbursement_date, notes) VALUES
    (v_user_id, v_loan_cash_id, 500.00,  '2026-03-24', NULL),
    (v_user_id, v_loan_cash_id, 500.00,  '2026-03-26', NULL),
    (v_user_id, v_loan_cash_id, 1000.00, '2026-03-29', NULL),
    (v_user_id, v_loan_cash_id, 2000.00, '2026-04-03', NULL),
    (v_user_id, v_loan_cash_id, 500.00,  '2026-04-05', NULL),
    (v_user_id, v_loan_cash_id, 500.00,  '2026-04-10', NULL),
    (v_user_id, v_loan_cash_id, 400.00,  '2026-04-18', NULL),
    (v_user_id, v_loan_cash_id, 500.00,  '2026-04-24', 'Eye exam advance'),
    (v_user_id, v_loan_cash_id, 200.00,  '2026-04-28', NULL),
    (v_user_id, v_loan_cash_id, 600.00,  '2026-05-05', NULL),
    (v_user_id, v_loan_cash_id, 1000.00, '2026-05-08', NULL),
    (v_user_id, v_loan_cash_id, 1000.00, '2026-05-08', NULL),
    (v_user_id, v_loan_cash_id, 6000.00, '2026-07-22', NULL),
    (v_user_id, v_loan_cash_id, 2000.00, '2026-07-31', NULL),
    (v_user_id, v_loan_cash_id, 2000.00, '2026-08-13', NULL),
    (v_user_id, v_loan_cash_id, 5000.00, '2026-08-26', NULL);

  -- ============================================
  -- Email account expenses (S$1,795.00)
  -- ============================================
  INSERT INTO disbursements (user_id, loan_id, amount, disbursement_date, notes) VALUES
    (v_user_id, v_loan_cash_id, 160.00, '2026-04-15', 'Email account x1 — Saidi Canada'),
    (v_user_id, v_loan_cash_id, 760.00, '2026-04-20', 'Email accounts x6 — Black Sea'),
    (v_user_id, v_loan_cash_id, 160.00, '2026-04-21', 'Email account x1 — Black Sea'),
    (v_user_id, v_loan_cash_id, 320.00, '2026-04-21', 'Email accounts x2 — Saidi Canada'),
    (v_user_id, v_loan_cash_id, 395.00, '2026-04-30', 'Email accounts x2 — Black Sea');

  -- ============================================
  -- Black Sea commission (S$776.00)
  -- ============================================
  INSERT INTO disbursements (user_id, loan_id, amount, disbursement_date, notes) VALUES
    (v_user_id, v_loan_cash_id, 776.00, '2026-08-26', 'Black Sea commission owed to Collin');

  -- ============================================
  -- Repayment (S$6,730.83)
  -- ============================================
  INSERT INTO payments (user_id, loan_id, amount, payment_date, notes) VALUES
    (v_user_id, v_loan_cash_id, 6730.83, '2026-05-26', 'Payment paid to Collin');

  RAISE NOTICE 'Collin Tan 26 Aug 2026 update applied to loan %.', v_loan_cash_id;
  RAISE NOTICE 'Added: S$26,271.00 owed, S$6,730.83 repaid (net +S$19,540.17).';

END $$;

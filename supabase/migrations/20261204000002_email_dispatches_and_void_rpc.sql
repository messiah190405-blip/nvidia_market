-- ============================================================================
-- NVIDIA MARKET — Migration 002: Email Dispatch Audit & Void RPC
-- Features:
--   • slip_email_dispatches table tracking customer email copies & audit status
--   • Trigger auto-archiving an email dispatch entry on every generated slip
--   • Updated v_transaction_slips_full view joining latest email dispatch status
--   • record_slip_email_dispatch(...) & void_sale_transaction(...) RPCs
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.slip_email_dispatches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slip_id UUID NOT NULL REFERENCES public.transaction_slips(id) ON DELETE CASCADE,
  transaction_id UUID NOT NULL REFERENCES public.transactions(id) ON DELETE CASCADE,
  recipient_email TEXT NOT NULL,
  recipient_name TEXT NOT NULL DEFAULT '',
  subject TEXT NOT NULL,
  delivery_channel TEXT NOT NULL DEFAULT 'in_app_archive'
    CHECK (delivery_channel IN ('edge_smtp', 'client_mail_share', 'in_app_archive')),
  delivery_status TEXT NOT NULL DEFAULT 'archived'
    CHECK (delivery_status IN ('queued', 'sent', 'opened_mail_client', 'failed', 'archived')),
  provider_message_id TEXT NOT NULL DEFAULT '',
  email_html TEXT NOT NULL DEFAULT '',
  email_text TEXT NOT NULL DEFAULT '',
  error_message TEXT NOT NULL DEFAULT '',
  dispatched_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_slip_email_dispatches_slip
  ON public.slip_email_dispatches(slip_id, dispatched_at DESC);

ALTER TABLE public.slip_email_dispatches ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Public read slip email dispatches" ON public.slip_email_dispatches;
CREATE POLICY "Public read slip email dispatches"
  ON public.slip_email_dispatches FOR SELECT USING (true);

-- Trigger: Automatically log an accountability dispatch row when any slip is issued
CREATE OR REPLACE FUNCTION public.fn_auto_archive_slip_email()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_email TEXT;
  v_name TEXT;
BEGIN
  v_email := COALESCE(NEW.slip_payload->'client'->>'email', '');
  v_name := COALESCE(NEW.issued_to_name, 'Valued Client');

  IF v_email <> '' THEN
    INSERT INTO public.slip_email_dispatches (
      slip_id,
      transaction_id,
      recipient_email,
      recipient_name,
      subject,
      delivery_channel,
      delivery_status,
      dispatched_at
    ) VALUES (
      NEW.id,
      NEW.transaction_id,
      v_email,
      v_name,
      'Official Nvidia Market Receipt • ' || NEW.slip_number,
      'in_app_archive',
      'archived',
      NEW.issued_at
    );
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auto_archive_slip_email ON public.transaction_slips;
CREATE TRIGGER trg_auto_archive_slip_email
  AFTER INSERT ON public.transaction_slips
  FOR EACH ROW EXECUTE FUNCTION public.fn_auto_archive_slip_email();

-- Refresh v_transaction_slips_full to include latest email dispatch metadata
CREATE OR REPLACE VIEW public.v_transaction_slips_full AS
SELECT
  ts.id AS slip_id,
  ts.slip_number,
  ts.verification_hash,
  ts.issued_at,
  ts.slip_payload,
  t.id AS transaction_id,
  t.transaction_ref,
  t.transaction_type,
  t.status,
  t.payment_method,
  t.subtotal,
  t.discount_amount,
  t.tax_rate,
  t.tax_amount,
  t.total_amount,
  t.notes,
  c.id AS client_id,
  c.full_name AS client_name,
  c.email AS client_email,
  c.company AS client_company,
  s.id AS salesperson_id,
  s.full_name AS salesperson_name,
  s.badge_code AS salesperson_badge,
  cb.build_code,
  cb.build_name,
  ed.delivery_status AS email_delivery_status,
  ed.delivery_channel AS email_channel,
  ed.recipient_email AS emailed_to,
  ed.dispatched_at AS emailed_at,
  ed.provider_message_id AS email_message_id
FROM public.transaction_slips ts
JOIN public.transactions t ON t.id = ts.transaction_id
JOIN public.profiles c ON c.id = t.client_id
JOIN public.profiles s ON s.id = t.salesperson_id
LEFT JOIN public.custom_builds cb ON cb.id = t.custom_build_id
LEFT JOIN LATERAL (
  SELECT d.delivery_status, d.delivery_channel, d.recipient_email, d.dispatched_at, d.provider_message_id
  FROM public.slip_email_dispatches d
  WHERE d.slip_id = ts.id
  ORDER BY d.dispatched_at DESC
  LIMIT 1
) ed ON true;

-- RPC: Record customer email dispatch audit entry
CREATE OR REPLACE FUNCTION public.record_slip_email_dispatch(
  p_slip_id UUID,
  p_transaction_id UUID,
  p_recipient_email TEXT,
  p_recipient_name TEXT,
  p_subject TEXT,
  p_channel TEXT DEFAULT 'edge_smtp',
  p_status TEXT DEFAULT 'sent',
  p_provider_message_id TEXT DEFAULT '',
  p_email_html TEXT DEFAULT '',
  p_email_text TEXT DEFAULT '',
  p_error_message TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_row JSONB;
BEGIN
  INSERT INTO public.slip_email_dispatches (
    slip_id,
    transaction_id,
    recipient_email,
    recipient_name,
    subject,
    delivery_channel,
    delivery_status,
    provider_message_id,
    email_html,
    email_text,
    error_message,
    dispatched_at
  ) VALUES (
    p_slip_id,
    p_transaction_id,
    p_recipient_email,
    COALESCE(p_recipient_name, ''),
    p_subject,
    COALESCE(p_channel, 'in_app_archive'),
    COALESCE(p_status, 'archived'),
    COALESCE(p_provider_message_id, ''),
    COALESCE(p_email_html, ''),
    COALESCE(p_email_text, ''),
    COALESCE(p_error_message, ''),
    now()
  )
  RETURNING to_jsonb(slip_email_dispatches.*) INTO v_row;

  RETURN v_row;
END;
$$;

-- RPC: Void transaction securely (triggers stock restoration + return audit movement)
CREATE OR REPLACE FUNCTION public.void_sale_transaction(p_transaction_id UUID)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_slip JSONB;
BEGIN
  UPDATE public.transactions
  SET status = 'voided'
  WHERE id = p_transaction_id AND status <> 'voided';

  SELECT to_jsonb(v) INTO v_slip
  FROM public.v_transaction_slips_full v
  WHERE v.transaction_id = p_transaction_id;

  RETURN v_slip;
END;
$$;

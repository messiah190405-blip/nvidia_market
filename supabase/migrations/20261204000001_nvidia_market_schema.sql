-- ============================================================================
-- NVIDIA MARKET — Production PostgreSQL / Supabase Schema
-- Features:
--   • Normalized relational tables for Catalog, Rig Builds, Inventory, Sales & Slips
--   • Automated Database Triggers for stock consistency, totals & slip generation
--   • Stored Procedures (RPCs) for atomic POS sales, restocking & build saving
--   • Multi-table JOIN Views for Market Catalog, Official Slips & Audit Ledger
--   • Row Level Security (RLS) policies
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- ----------------------------------------------------------------------------
-- 1. SEQUENCES & HELPERS
-- ----------------------------------------------------------------------------
CREATE SEQUENCE IF NOT EXISTS public.slip_number_seq START WITH 1001 INCREMENT BY 1;
CREATE SEQUENCE IF NOT EXISTS public.build_code_seq START WITH 501 INCREMENT BY 1;
CREATE SEQUENCE IF NOT EXISTS public.tx_ref_seq START WITH 2001 INCREMENT BY 1;

-- ----------------------------------------------------------------------------
-- 2. TABLES
-- ----------------------------------------------------------------------------

-- Product categories (RTX GPUs, AI Compute, Workstation CPUs, Motherboards, etc.)
CREATE TABLE IF NOT EXISTS public.categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT NOT NULL UNIQUE,
  name TEXT NOT NULL,
  description TEXT NOT NULL DEFAULT '',
  svg_key TEXT NOT NULL DEFAULT 'gpu_rtx',
  sort_order INTEGER NOT NULL DEFAULT 0,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Unified profiles for Nvidia Salespeople and Clients
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_user_id UUID UNIQUE REFERENCES auth.users(id) ON DELETE SET NULL,
  full_name TEXT NOT NULL,
  email TEXT NOT NULL UNIQUE,
  phone TEXT NOT NULL DEFAULT '',
  company TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL CHECK (role IN ('client', 'salesperson', 'admin')),
  badge_code TEXT NOT NULL DEFAULT '',
  lifetime_spend NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  transaction_count INTEGER NOT NULL DEFAULT 0,
  sales_total NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Nvidia Hardware & Compatible Rig Components Catalog
CREATE TABLE IF NOT EXISTS public.products (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  sku TEXT NOT NULL UNIQUE,
  category_id UUID NOT NULL REFERENCES public.categories(id) ON DELETE RESTRICT,
  name TEXT NOT NULL,
  series TEXT NOT NULL DEFAULT '',
  architecture TEXT NOT NULL DEFAULT '',
  short_tagline TEXT NOT NULL DEFAULT '',
  description TEXT NOT NULL DEFAULT '',
  unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
  stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
  reorder_threshold INTEGER NOT NULL DEFAULT 5 CHECK (reorder_threshold >= 0),
  total_sold INTEGER NOT NULL DEFAULT 0 CHECK (total_sold >= 0),
  wattage_tdp INTEGER NOT NULL DEFAULT 0 CHECK (wattage_tdp >= 0),
  vram_gb INTEGER NOT NULL DEFAULT 0 CHECK (vram_gb >= 0),
  interface_slot TEXT NOT NULL DEFAULT 'PCIe 5.0 x16',
  form_factor TEXT NOT NULL DEFAULT 'Standard',
  specs JSONB NOT NULL DEFAULT '{}'::jsonb,
  svg_asset_key TEXT NOT NULL DEFAULT 'gpu_rtx',
  is_active BOOLEAN NOT NULL DEFAULT true,
  last_restocked_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Custom Nvidia Rig / Workstation Configurations built by clients
CREATE TABLE IF NOT EXISTS public.custom_builds (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  build_code TEXT NOT NULL UNIQUE DEFAULT ('RIG-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.build_code_seq')::text, 4, '0')),
  client_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  build_name TEXT NOT NULL,
  use_case TEXT NOT NULL DEFAULT 'AI & Deep Learning',
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'submitted', 'purchased', 'cancelled')),
  total_price NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  total_wattage INTEGER NOT NULL DEFAULT 0,
  total_vram_gb INTEGER NOT NULL DEFAULT 0,
  component_count INTEGER NOT NULL DEFAULT 0,
  compatibility_notes TEXT NOT NULL DEFAULT 'All components verified.',
  notes TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.custom_build_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  build_id UUID NOT NULL REFERENCES public.custom_builds(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  slot_role TEXT NOT NULL,
  quantity INTEGER NOT NULL DEFAULT 1 CHECK (quantity > 0),
  unit_price_snapshot NUMERIC(12, 2) NOT NULL DEFAULT 0.00,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  UNIQUE (build_id, product_id, slot_role)
);

-- Transactions between Nvidia Salesperson and Client
CREATE TABLE IF NOT EXISTS public.transactions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_ref TEXT NOT NULL UNIQUE DEFAULT ('TX-' || to_char(now(), 'YYYY') || '-' || lpad(nextval('public.tx_ref_seq')::text, 5, '0')),
  transaction_type TEXT NOT NULL DEFAULT 'direct_sale' CHECK (transaction_type IN ('direct_sale', 'custom_build_sale', 'client_order')),
  client_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  salesperson_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  custom_build_id UUID REFERENCES public.custom_builds(id) ON DELETE SET NULL,
  subtotal NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (subtotal >= 0),
  discount_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (discount_amount >= 0),
  tax_rate NUMERIC(5, 4) NOT NULL DEFAULT 0.0825 CHECK (tax_rate >= 0 AND tax_rate <= 0.5),
  tax_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (tax_amount >= 0),
  total_amount NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (total_amount >= 0),
  payment_method TEXT NOT NULL DEFAULT 'card' CHECK (payment_method IN ('card', 'wire_transfer', 'corporate_po', 'cash', 'nvidia_credit')),
  status TEXT NOT NULL DEFAULT 'completed' CHECK (status IN ('pending', 'completed', 'voided')),
  notes TEXT NOT NULL DEFAULT '',
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.transaction_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  transaction_id UUID NOT NULL REFERENCES public.transactions(id) ON DELETE CASCADE,
  product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE RESTRICT,
  quantity INTEGER NOT NULL CHECK (quantity > 0),
  unit_price NUMERIC(12, 2) NOT NULL CHECK (unit_price >= 0),
  line_total NUMERIC(12, 2) NOT NULL DEFAULT 0.00 CHECK (line_total >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Inventory Audit Ledger (tracks every restock, sale, void return & adjustment)
CREATE TABLE IF NOT EXISTS public.inventory_movements (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  product_id UUID NOT NULL REFERENCES public.products(id) ON DELETE CASCADE,
  performed_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  movement_type TEXT NOT NULL CHECK (movement_type IN ('restock', 'sale', 'return', 'adjustment', 'initial')),
  quantity_delta INTEGER NOT NULL,
  stock_before INTEGER NOT NULL,
  stock_after INTEGER NOT NULL CHECK (stock_after >= 0),
  reference_note TEXT NOT NULL DEFAULT '',
  transaction_id UUID REFERENCES public.transactions(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Auto-generated Official Transaction Slips
CREATE TABLE IF NOT EXISTS public.transaction_slips (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slip_number TEXT NOT NULL UNIQUE,
  transaction_id UUID NOT NULL UNIQUE REFERENCES public.transactions(id) ON DELETE CASCADE,
  issued_to_name TEXT NOT NULL,
  issued_by_name TEXT NOT NULL,
  verification_hash TEXT NOT NULL,
  slip_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  issued_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- Helpful Indexes
CREATE INDEX IF NOT EXISTS idx_products_category ON public.products(category_id);
CREATE INDEX IF NOT EXISTS idx_products_active ON public.products(is_active);
CREATE INDEX IF NOT EXISTS idx_tx_client ON public.transactions(client_id);
CREATE INDEX IF NOT EXISTS idx_tx_salesperson ON public.transactions(salesperson_id);
CREATE INDEX IF NOT EXISTS idx_tx_items_tx ON public.transaction_items(transaction_id);
CREATE INDEX IF NOT EXISTS idx_movements_product ON public.inventory_movements(product_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_slips_number ON public.transaction_slips(slip_number);

-- ----------------------------------------------------------------------------
-- 3. TRIGGER FUNCTIONS FOR DATA CONSISTENCY & INTEGRITY
-- ----------------------------------------------------------------------------

-- 3A. Generic updated_at timestamp trigger
CREATE OR REPLACE FUNCTION public.fn_set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_profiles_updated_at ON public.profiles;
CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_products_updated_at ON public.products;
CREATE TRIGGER trg_products_updated_at
  BEFORE UPDATE ON public.products
  FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_custom_builds_updated_at ON public.custom_builds;
CREATE TRIGGER trg_custom_builds_updated_at
  BEFORE UPDATE ON public.custom_builds
  FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();

DROP TRIGGER IF EXISTS trg_transactions_updated_at ON public.transactions;
CREATE TRIGGER trg_transactions_updated_at
  BEFORE UPDATE ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.fn_set_updated_at();

-- 3B. Inventory Movements Trigger (applies restock / adjustment / initial deltas)
-- Note: 'sale' and 'return' movements are logged by transaction triggers which update stock directly
-- to avoid double-application.
CREATE OR REPLACE FUNCTION public.fn_apply_manual_inventory_movement()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_current_stock INTEGER;
  v_new_stock INTEGER;
BEGIN
  IF NEW.movement_type IN ('restock', 'adjustment', 'initial') THEN
    SELECT stock_quantity INTO v_current_stock
    FROM public.products
    WHERE id = NEW.product_id
    FOR UPDATE;

    IF NOT FOUND THEN
      RAISE EXCEPTION 'Product % not found for inventory movement', NEW.product_id;
    END IF;

    v_new_stock := v_current_stock + NEW.quantity_delta;
    IF v_new_stock < 0 THEN
      RAISE EXCEPTION 'Inventory adjustment would result in negative stock (% + % = %)',
        v_current_stock, NEW.quantity_delta, v_new_stock;
    END IF;

    NEW.stock_before := v_current_stock;
    NEW.stock_after := v_new_stock;

    UPDATE public.products
    SET stock_quantity = v_new_stock,
        last_restocked_at = CASE WHEN NEW.movement_type IN ('restock', 'initial') THEN now() ELSE last_restocked_at END,
        updated_at = now()
    WHERE id = NEW.product_id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_apply_manual_inventory_movement ON public.inventory_movements;
CREATE TRIGGER trg_apply_manual_inventory_movement
  BEFORE INSERT ON public.inventory_movements
  FOR EACH ROW EXECUTE FUNCTION public.fn_apply_manual_inventory_movement();

-- 3C. Validate Stock & Compute Line Total BEFORE inserting/updating transaction_items
CREATE OR REPLACE FUNCTION public.fn_validate_transaction_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_product RECORD;
  v_tx_status TEXT;
  v_qty_needed INTEGER;
BEGIN
  SELECT status INTO v_tx_status
  FROM public.transactions
  WHERE id = NEW.transaction_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Parent transaction % does not exist', NEW.transaction_id;
  END IF;

  SELECT id, name, unit_price, stock_quantity, is_active
  INTO v_product
  FROM public.products
  WHERE id = NEW.product_id
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Product % does not exist', NEW.product_id;
  END IF;

  IF NOT v_product.is_active THEN
    RAISE EXCEPTION 'Product "%" is currently archived and cannot be sold', v_product.name;
  END IF;

  -- Enforce authoritative catalog price if not explicitly provided
  IF NEW.unit_price IS NULL OR NEW.unit_price <= 0 THEN
    NEW.unit_price := v_product.unit_price;
  END IF;

  NEW.line_total := round((NEW.quantity * NEW.unit_price)::numeric, 2);

  IF v_tx_status <> 'voided' THEN
    IF TG_OP = 'INSERT' THEN
      v_qty_needed := NEW.quantity;
    ELSE
      v_qty_needed := NEW.quantity - OLD.quantity;
    END IF;

    IF v_qty_needed > 0 AND v_product.stock_quantity < v_qty_needed THEN
      RAISE EXCEPTION 'Insufficient stock for "%": available %, requested additional %',
        v_product.name, v_product.stock_quantity, v_qty_needed;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validate_transaction_item ON public.transaction_items;
CREATE TRIGGER trg_validate_transaction_item
  BEFORE INSERT OR UPDATE ON public.transaction_items
  FOR EACH ROW EXECUTE FUNCTION public.fn_validate_transaction_item();

-- 3D. Helper to rebuild authoritative JSONB slip snapshot from multi-table JOINs
CREATE OR REPLACE FUNCTION public.fn_refresh_slip_snapshot(p_transaction_id UUID)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
  v_tx RECORD;
  v_items JSONB;
  v_build JSONB;
  v_payload JSONB;
  v_hash TEXT;
BEGIN
  SELECT
    t.id,
    t.transaction_ref,
    t.transaction_type,
    t.subtotal,
    t.discount_amount,
    t.tax_rate,
    t.tax_amount,
    t.total_amount,
    t.payment_method,
    t.status,
    t.notes,
    t.created_at,
    t.custom_build_id,
    c.full_name AS client_name,
    c.email AS client_email,
    c.company AS client_company,
    s.full_name AS salesperson_name,
    s.badge_code AS salesperson_badge,
    s.email AS salesperson_email
  INTO v_tx
  FROM public.transactions t
  JOIN public.profiles c ON c.id = t.client_id
  JOIN public.profiles s ON s.id = t.salesperson_id
  WHERE t.id = p_transaction_id;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'product_id', p.id,
      'sku', p.sku,
      'name', p.name,
      'category', cat.name,
      'quantity', ti.quantity,
      'unit_price', ti.unit_price,
      'line_total', ti.line_total
    ) ORDER BY ti.created_at
  ), '[]'::jsonb)
  INTO v_items
  FROM public.transaction_items ti
  JOIN public.products p ON p.id = ti.product_id
  JOIN public.categories cat ON cat.id = p.category_id
  WHERE ti.transaction_id = p_transaction_id;

  IF v_tx.custom_build_id IS NOT NULL THEN
    SELECT jsonb_build_object(
      'build_code', cb.build_code,
      'build_name', cb.build_name,
      'use_case', cb.use_case,
      'total_wattage', cb.total_wattage,
      'total_vram_gb', cb.total_vram_gb
    )
    INTO v_build
    FROM public.custom_builds cb
    WHERE cb.id = v_tx.custom_build_id;
  ELSE
    v_build := NULL;
  END IF;

  v_payload := jsonb_build_object(
    'transaction_ref', v_tx.transaction_ref,
    'transaction_type', v_tx.transaction_type,
    'status', v_tx.status,
    'payment_method', v_tx.payment_method,
    'client', jsonb_build_object(
      'name', v_tx.client_name,
      'email', v_tx.client_email,
      'company', v_tx.client_company
    ),
    'salesperson', jsonb_build_object(
      'name', v_tx.salesperson_name,
      'badge', v_tx.salesperson_badge,
      'email', v_tx.salesperson_email
    ),
    'custom_build', v_build,
    'items', v_items,
    'subtotal', v_tx.subtotal,
    'discount_amount', v_tx.discount_amount,
    'tax_rate', v_tx.tax_rate,
    'tax_amount', v_tx.tax_amount,
    'total_amount', v_tx.total_amount,
    'notes', v_tx.notes,
    'issued_timestamp', v_tx.created_at
  );

  v_hash := encode(
    digest(v_tx.id::text || '|' || v_tx.transaction_ref || '|' || v_tx.total_amount::text || '|' || v_items::text, 'sha256'),
    'hex'
  );

  UPDATE public.transaction_slips
  SET issued_to_name = v_tx.client_name,
      issued_by_name = v_tx.salesperson_name,
      verification_hash = substr(upper(v_hash), 1, 16),
      slip_payload = v_payload
  WHERE transaction_id = p_transaction_id;
END;
$$;

-- 3E. Helper to recalculate transaction subtotal, tax, total & refresh profile metrics + slip
CREATE OR REPLACE FUNCTION public.fn_recalculate_transaction(p_transaction_id UUID)
RETURNS VOID
LANGUAGE plpgsql
AS $$
DECLARE
  v_subtotal NUMERIC(12, 2);
  v_discount NUMERIC(12, 2);
  v_tax_rate NUMERIC(5, 4);
  v_taxable NUMERIC(12, 2);
  v_tax NUMERIC(12, 2);
  v_total NUMERIC(12, 2);
  v_client_id UUID;
  v_salesperson_id UUID;
BEGIN
  SELECT COALESCE(SUM(line_total), 0.00)
  INTO v_subtotal
  FROM public.transaction_items
  WHERE transaction_id = p_transaction_id;

  SELECT discount_amount, tax_rate, client_id, salesperson_id
  INTO v_discount, v_tax_rate, v_client_id, v_salesperson_id
  FROM public.transactions
  WHERE id = p_transaction_id;

  IF NOT FOUND THEN
    RETURN;
  END IF;

  v_taxable := GREATEST(v_subtotal - v_discount, 0.00);
  v_tax := round((v_taxable * v_tax_rate)::numeric, 2);
  v_total := round((v_taxable + v_tax)::numeric, 2);

  UPDATE public.transactions
  SET subtotal = v_subtotal,
      tax_amount = v_tax,
      total_amount = v_total,
      updated_at = now()
  WHERE id = p_transaction_id;

  -- Sync client lifetime spend & transaction count
  UPDATE public.profiles p
  SET lifetime_spend = COALESCE((
        SELECT SUM(total_amount) FROM public.transactions
        WHERE client_id = v_client_id AND status = 'completed'
      ), 0.00),
      transaction_count = (
        SELECT COUNT(*) FROM public.transactions
        WHERE client_id = v_client_id AND status = 'completed'
      )
  WHERE p.id = v_client_id;

  -- Sync salesperson sales total
  UPDATE public.profiles p
  SET sales_total = COALESCE((
        SELECT SUM(total_amount) FROM public.transactions
        WHERE salesperson_id = v_salesperson_id AND status = 'completed'
      ), 0.00)
  WHERE p.id = v_salesperson_id;

  PERFORM public.fn_refresh_slip_snapshot(p_transaction_id);
END;
$$;

-- 3F. Deduct/Restore Stock & Log Inventory Movement AFTER transaction_items changes
CREATE OR REPLACE FUNCTION public.fn_sync_stock_and_totals_on_item()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_tx RECORD;
  v_before INTEGER;
  v_after INTEGER;
  v_delta INTEGER;
  v_target_tx_id UUID;
BEGIN
  v_target_tx_id := COALESCE(NEW.transaction_id, OLD.transaction_id);

  SELECT id, transaction_ref, status, salesperson_id
  INTO v_tx
  FROM public.transactions
  WHERE id = v_target_tx_id;

  IF FOUND AND v_tx.status <> 'voided' THEN
    IF TG_OP = 'INSERT' THEN
      SELECT stock_quantity INTO v_before FROM public.products WHERE id = NEW.product_id FOR UPDATE;
      v_after := v_before - NEW.quantity;
      UPDATE public.products
      SET stock_quantity = v_after,
          total_sold = total_sold + NEW.quantity,
          updated_at = now()
      WHERE id = NEW.product_id;

      INSERT INTO public.inventory_movements (
        product_id, performed_by, movement_type, quantity_delta,
        stock_before, stock_after, reference_note, transaction_id
      ) VALUES (
        NEW.product_id, v_tx.salesperson_id, 'sale', -NEW.quantity,
        v_before, v_after, 'Sold via ' || v_tx.transaction_ref, v_tx.id
      );

    ELSIF TG_OP = 'UPDATE' AND NEW.quantity <> OLD.quantity THEN
      v_delta := NEW.quantity - OLD.quantity;
      SELECT stock_quantity INTO v_before FROM public.products WHERE id = NEW.product_id FOR UPDATE;
      v_after := v_before - v_delta;
      UPDATE public.products
      SET stock_quantity = v_after,
          total_sold = GREATEST(total_sold + v_delta, 0),
          updated_at = now()
      WHERE id = NEW.product_id;

      INSERT INTO public.inventory_movements (
        product_id, performed_by, movement_type, quantity_delta,
        stock_before, stock_after, reference_note, transaction_id
      ) VALUES (
        NEW.product_id, v_tx.salesperson_id,
        CASE WHEN v_delta > 0 THEN 'sale' ELSE 'return' END,
        -v_delta, v_before, v_after,
        'Updated line item in ' || v_tx.transaction_ref, v_tx.id
      );

    ELSIF TG_OP = 'DELETE' THEN
      SELECT stock_quantity INTO v_before FROM public.products WHERE id = OLD.product_id FOR UPDATE;
      v_after := v_before + OLD.quantity;
      UPDATE public.products
      SET stock_quantity = v_after,
          total_sold = GREATEST(total_sold - OLD.quantity, 0),
          updated_at = now()
      WHERE id = OLD.product_id;

      INSERT INTO public.inventory_movements (
        product_id, performed_by, movement_type, quantity_delta,
        stock_before, stock_after, reference_note, transaction_id
      ) VALUES (
        OLD.product_id, v_tx.salesperson_id, 'return', OLD.quantity,
        v_before, v_after, 'Removed line item from ' || v_tx.transaction_ref, v_tx.id
      );
    END IF;
  END IF;

  PERFORM public.fn_recalculate_transaction(v_target_tx_id);
  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_stock_and_totals_on_item ON public.transaction_items;
CREATE TRIGGER trg_sync_stock_and_totals_on_item
  AFTER INSERT OR UPDATE OR DELETE ON public.transaction_items
  FOR EACH ROW EXECUTE FUNCTION public.fn_sync_stock_and_totals_on_item();

-- 3G. Auto-Generate Transaction Slip on EVERY Transaction INSERT
CREATE OR REPLACE FUNCTION public.fn_auto_generate_transaction_slip()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_slip_no TEXT;
  v_client_name TEXT;
  v_salesperson_name TEXT;
BEGIN
  v_slip_no := 'NVD-' || to_char(NEW.created_at, 'YYYY') || '-' || lpad(nextval('public.slip_number_seq')::text, 6, '0');

  SELECT full_name INTO v_client_name FROM public.profiles WHERE id = NEW.client_id;
  SELECT full_name INTO v_salesperson_name FROM public.profiles WHERE id = NEW.salesperson_id;

  INSERT INTO public.transaction_slips (
    slip_number, transaction_id, issued_to_name, issued_by_name, verification_hash, issued_at
  ) VALUES (
    v_slip_no,
    NEW.id,
    COALESCE(v_client_name, 'Valued Client'),
    COALESCE(v_salesperson_name, 'Nvidia Sales Specialist'),
    substr(upper(encode(digest(NEW.id::text || '|' || v_slip_no, 'sha256'), 'hex')), 1, 16),
    NEW.created_at
  )
  ON CONFLICT (transaction_id) DO NOTHING;

  PERFORM public.fn_refresh_slip_snapshot(NEW.id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_auto_generate_transaction_slip ON public.transactions;
CREATE TRIGGER trg_auto_generate_transaction_slip
  AFTER INSERT ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.fn_auto_generate_transaction_slip();

-- 3H. Handle Voiding / Discount / Tax updates on transactions
CREATE OR REPLACE FUNCTION public.fn_on_transaction_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_item RECORD;
  v_before INTEGER;
  v_after INTEGER;
BEGIN
  IF pg_trigger_depth() > 1 THEN
    RETURN NEW;
  END IF;

  -- If voided, restore all line item stock and record return movements
  IF OLD.status <> 'voided' AND NEW.status = 'voided' THEN
    FOR v_item IN
      SELECT product_id, quantity FROM public.transaction_items WHERE transaction_id = NEW.id
    LOOP
      SELECT stock_quantity INTO v_before FROM public.products WHERE id = v_item.product_id FOR UPDATE;
      v_after := v_before + v_item.quantity;
      UPDATE public.products
      SET stock_quantity = v_after,
          total_sold = GREATEST(total_sold - v_item.quantity, 0),
          updated_at = now()
      WHERE id = v_item.product_id;

      INSERT INTO public.inventory_movements (
        product_id, performed_by, movement_type, quantity_delta,
        stock_before, stock_after, reference_note, transaction_id
      ) VALUES (
        v_item.product_id, NEW.salesperson_id, 'return', v_item.quantity,
        v_before, v_after, 'Voided transaction ' || NEW.transaction_ref, NEW.id
      );
    END LOOP;
  END IF;

  PERFORM public.fn_recalculate_transaction(NEW.id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_on_transaction_update ON public.transactions;
CREATE TRIGGER trg_on_transaction_update
  AFTER UPDATE OF status, discount_amount, tax_rate ON public.transactions
  FOR EACH ROW EXECUTE FUNCTION public.fn_on_transaction_update();

-- 3I. Recalculate Custom Build Metrics Trigger (total price, wattage, VRAM, compatibility)
CREATE OR REPLACE FUNCTION public.fn_recalculate_custom_build()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_build_id UUID;
  v_agg RECORD;
  v_psu_watts INTEGER := 0;
  v_compat TEXT := 'All selected Nvidia components verified for thermal and power balance.';
BEGIN
  v_build_id := COALESCE(NEW.build_id, OLD.build_id);

  SELECT
    COALESCE(SUM(cbi.quantity * p.unit_price), 0.00) AS total_price,
    COALESCE(SUM(CASE WHEN cat.slug <> 'power-cooling' THEN cbi.quantity * p.wattage_tdp ELSE 0 END), 0) AS draw_watts,
    COALESCE(SUM(cbi.quantity * p.vram_gb), 0) AS total_vram,
    COALESCE(SUM(cbi.quantity), 0) AS comp_count
  INTO v_agg
  FROM public.custom_build_items cbi
  JOIN public.products p ON p.id = cbi.product_id
  JOIN public.categories cat ON cat.id = p.category_id
  WHERE cbi.build_id = v_build_id;

  SELECT COALESCE(MAX((p.specs->>'psu_capacity_w')::integer), 0)
  INTO v_psu_watts
  FROM public.custom_build_items cbi
  JOIN public.products p ON p.id = cbi.product_id
  WHERE cbi.build_id = v_build_id AND p.specs ? 'psu_capacity_w';

  IF v_psu_watts > 0 AND v_agg.draw_watts > (v_psu_watts * 0.85) THEN
    v_compat := format('Power warning: Estimated load %sW exceeds 85%% of %sW PSU headroom.', v_agg.draw_watts, v_psu_watts);
  ELSIF v_agg.comp_count = 0 THEN
    v_compat := 'Empty build — select a flagship Nvidia GPU to begin.';
  END IF;

  UPDATE public.custom_builds
  SET total_price = v_agg.total_price,
      total_wattage = v_agg.draw_watts,
      total_vram_gb = v_agg.total_vram,
      component_count = v_agg.comp_count,
      compatibility_notes = v_compat,
      updated_at = now()
  WHERE id = v_build_id;

  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_recalculate_custom_build ON public.custom_build_items;
CREATE TRIGGER trg_recalculate_custom_build
  AFTER INSERT OR UPDATE OR DELETE ON public.custom_build_items
  FOR EACH ROW EXECUTE FUNCTION public.fn_recalculate_custom_build();

-- ----------------------------------------------------------------------------
-- 4. VIEWS WITH MULTI-TABLE JOINS
-- ----------------------------------------------------------------------------

CREATE OR REPLACE VIEW public.v_market_catalog AS
SELECT
  p.*,
  c.slug AS category_slug,
  c.name AS category_name,
  c.svg_key AS category_svg_key,
  CASE
    WHEN p.stock_quantity = 0 THEN 'out_of_stock'
    WHEN p.stock_quantity <= p.reorder_threshold THEN 'low_stock'
    ELSE 'in_stock'
  END AS stock_status
FROM public.products p
JOIN public.categories c ON c.id = p.category_id
WHERE p.is_active = true;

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
  cb.build_name
FROM public.transaction_slips ts
JOIN public.transactions t ON t.id = ts.transaction_id
JOIN public.profiles c ON c.id = t.client_id
JOIN public.profiles s ON s.id = t.salesperson_id
LEFT JOIN public.custom_builds cb ON cb.id = t.custom_build_id;

CREATE OR REPLACE VIEW public.v_inventory_audit_log AS
SELECT
  im.id,
  im.movement_type,
  im.quantity_delta,
  im.stock_before,
  im.stock_after,
  im.reference_note,
  im.created_at,
  p.id AS product_id,
  p.sku,
  p.name AS product_name,
  cat.name AS category_name,
  pr.full_name AS performed_by_name,
  pr.badge_code AS performed_by_badge,
  t.transaction_ref
FROM public.inventory_movements im
JOIN public.products p ON p.id = im.product_id
JOIN public.categories cat ON cat.id = p.category_id
LEFT JOIN public.profiles pr ON pr.id = im.performed_by
LEFT JOIN public.transactions t ON t.id = im.transaction_id;

-- ----------------------------------------------------------------------------
-- 5. STORED PROCEDURES / RPC FUNCTIONS
-- ----------------------------------------------------------------------------

-- 5A. Atomic POS / Build Sale Transaction + Auto-Generated Slip
CREATE OR REPLACE FUNCTION public.create_sale_transaction(
  p_client_id UUID,
  p_salesperson_id UUID,
  p_items JSONB, -- [{"product_id": "uuid", "quantity": 1}, ...]
  p_payment_method TEXT DEFAULT 'card',
  p_discount_amount NUMERIC DEFAULT 0.00,
  p_custom_build_id UUID DEFAULT NULL,
  p_transaction_type TEXT DEFAULT 'direct_sale',
  p_notes TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_tx_id UUID;
  v_item JSONB;
  v_slip JSONB;
BEGIN
  IF p_items IS NULL OR jsonb_array_length(p_items) = 0 THEN
    RAISE EXCEPTION 'Cannot create a transaction with no items';
  END IF;

  INSERT INTO public.transactions (
    transaction_type, client_id, salesperson_id, custom_build_id,
    discount_amount, payment_method, status, notes
  ) VALUES (
    p_transaction_type, p_client_id, p_salesperson_id, p_custom_build_id,
    COALESCE(p_discount_amount, 0.00), p_payment_method, 'completed', COALESCE(p_notes, '')
  )
  RETURNING id INTO v_tx_id;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
  LOOP
    INSERT INTO public.transaction_items (transaction_id, product_id, quantity, unit_price)
    VALUES (
      v_tx_id,
      (v_item->>'product_id')::uuid,
      (v_item->>'quantity')::integer,
      0 -- trigger enforces authoritative product catalog price
    );
  END LOOP;

  IF p_custom_build_id IS NOT NULL THEN
    UPDATE public.custom_builds
    SET status = 'purchased', updated_at = now()
    WHERE id = p_custom_build_id;
  END IF;

  SELECT to_jsonb(v) INTO v_slip
  FROM public.v_transaction_slips_full v
  WHERE v.transaction_id = v_tx_id;

  RETURN v_slip;
END;
$$;

-- 5B. Salesperson Restock Existing Product
CREATE OR REPLACE FUNCTION public.add_stock_to_product(
  p_product_id UUID,
  p_quantity_added INTEGER,
  p_salesperson_id UUID,
  p_note TEXT DEFAULT 'Warehouse replenishment'
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_result JSONB;
BEGIN
  IF p_quantity_added <= 0 THEN
    RAISE EXCEPTION 'Quantity added must be greater than zero';
  END IF;

  INSERT INTO public.inventory_movements (
    product_id, performed_by, movement_type, quantity_delta,
    stock_before, stock_after, reference_note
  ) VALUES (
    p_product_id, p_salesperson_id, 'restock', p_quantity_added,
    0, 0, COALESCE(p_note, 'Warehouse replenishment')
  );

  SELECT to_jsonb(v) INTO v_result
  FROM public.v_market_catalog v
  WHERE v.id = p_product_id;

  RETURN v_result;
END;
$$;

-- 5C. Salesperson Add New Nvidia Product with Initial Stock
CREATE OR REPLACE FUNCTION public.create_nvidia_product(
  p_sku TEXT,
  p_category_id UUID,
  p_name TEXT,
  p_series TEXT,
  p_architecture TEXT,
  p_short_tagline TEXT,
  p_description TEXT,
  p_unit_price NUMERIC,
  p_initial_stock INTEGER,
  p_wattage_tdp INTEGER,
  p_vram_gb INTEGER,
  p_interface_slot TEXT,
  p_form_factor TEXT,
  p_svg_asset_key TEXT,
  p_salesperson_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_product_id UUID;
  v_result JSONB;
BEGIN
  INSERT INTO public.products (
    sku, category_id, name, series, architecture, short_tagline, description,
    unit_price, stock_quantity, wattage_tdp, vram_gb, interface_slot, form_factor,
    svg_asset_key, last_restocked_at
  ) VALUES (
    p_sku, p_category_id, p_name, p_series, p_architecture, p_short_tagline, p_description,
    p_unit_price, 0, p_wattage_tdp, p_vram_gb, p_interface_slot, p_form_factor,
    COALESCE(p_svg_asset_key, 'gpu_rtx'), now()
  )
  RETURNING id INTO v_product_id;

  IF p_initial_stock > 0 THEN
    INSERT INTO public.inventory_movements (
      product_id, performed_by, movement_type, quantity_delta,
      stock_before, stock_after, reference_note
    ) VALUES (
      v_product_id, p_salesperson_id, 'initial', p_initial_stock,
      0, 0, 'Initial product onboarding'
    );
  END IF;

  SELECT to_jsonb(v) INTO v_result
  FROM public.v_market_catalog v
  WHERE v.id = v_product_id;

  RETURN v_result;
END;
$$;

-- 5D. Save Custom Nvidia Build with Trigger-Calculated Metrics
CREATE OR REPLACE FUNCTION public.save_custom_build(
  p_client_id UUID,
  p_build_name TEXT,
  p_use_case TEXT,
  p_items JSONB, -- [{"product_id": "uuid", "slot_role": "GPU", "quantity": 1}, ...]
  p_status TEXT DEFAULT 'submitted',
  p_notes TEXT DEFAULT ''
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_build_id UUID;
  v_item JSONB;
  v_price NUMERIC(12, 2);
  v_result JSONB;
BEGIN
  INSERT INTO public.custom_builds (client_id, build_name, use_case, status, notes)
  VALUES (p_client_id, p_build_name, p_use_case, COALESCE(p_status, 'submitted'), COALESCE(p_notes, ''))
  RETURNING id INTO v_build_id;

  FOR v_item IN SELECT * FROM jsonb_array_elements(p_items)
  LOOP
    SELECT unit_price INTO v_price FROM public.products WHERE id = (v_item->>'product_id')::uuid;
    INSERT INTO public.custom_build_items (build_id, product_id, slot_role, quantity, unit_price_snapshot)
    VALUES (
      v_build_id,
      (v_item->>'product_id')::uuid,
      v_item->>'slot_role',
      COALESCE((v_item->>'quantity')::integer, 1),
      COALESCE(v_price, 0.00)
    );
  END LOOP;

  SELECT jsonb_build_object(
    'build', to_jsonb(cb),
    'items', COALESCE((
      SELECT jsonb_agg(
        jsonb_build_object(
          'slot_role', cbi.slot_role,
          'quantity', cbi.quantity,
          'product', to_jsonb(p)
        )
      )
      FROM public.custom_build_items cbi
      JOIN public.products p ON p.id = cbi.product_id
      WHERE cbi.build_id = cb.id
    ), '[]'::jsonb)
  )
  INTO v_result
  FROM public.custom_builds cb
  WHERE cb.id = v_build_id;

  RETURN v_result;
END;
$$;

-- 5E. Fetch Full Official Transaction Slip Details via Multi-Table Join
CREATE OR REPLACE FUNCTION public.get_transaction_slip_details(p_transaction_id UUID)
RETURNS JSONB
LANGUAGE sql
STABLE
AS $$
  SELECT to_jsonb(v)
  FROM public.v_transaction_slips_full v
  WHERE v.transaction_id = p_transaction_id;
$$;

-- ----------------------------------------------------------------------------
-- 6. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
ALTER TABLE public.categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.products ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.custom_builds ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.custom_build_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.inventory_movements ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.transaction_slips ENABLE ROW LEVEL SECURITY;

-- Public read access for market catalog & demo/authenticated operations
-- (Tighten these policies with auth.uid() checks before production multi-tenant deployment)
CREATE POLICY "Public read categories" ON public.categories FOR SELECT USING (true);
CREATE POLICY "Public read products" ON public.products FOR SELECT USING (true);
CREATE POLICY "Public read profiles" ON public.profiles FOR SELECT USING (true);
CREATE POLICY "Public insert profiles" ON public.profiles FOR INSERT WITH CHECK (true);
CREATE POLICY "Public read builds" ON public.custom_builds FOR SELECT USING (true);
CREATE POLICY "Public write builds" ON public.custom_builds FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public write build items" ON public.custom_build_items FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "Public read transactions" ON public.transactions FOR SELECT USING (true);
CREATE POLICY "Public read tx items" ON public.transaction_items FOR SELECT USING (true);
CREATE POLICY "Public read inventory movements" ON public.inventory_movements FOR SELECT USING (true);
CREATE POLICY "Public read slips" ON public.transaction_slips FOR SELECT USING (true);

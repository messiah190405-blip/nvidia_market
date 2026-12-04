# Nvidia Market — Supabase Backend Setup

This directory contains the complete PostgreSQL schema, database triggers, stored procedures (RPCs), multi-table join views, email dispatch audit trail, and seed catalog for **Nvidia Market**.

## 1. Apply Schema, Email Audit & Seed Data in Supabase

1. Open your Supabase Project Dashboard → **SQL Editor**.
2. Paste and run [`migrations/20261204000001_nvidia_market_schema.sql`](migrations/20261204000001_nvidia_market_schema.sql).
3. Paste and run [`migrations/20261204000002_email_dispatches_and_void_rpc.sql`](migrations/20261204000002_email_dispatches_and_void_rpc.sql).
4. Paste and run [`seed.sql`](seed.sql).

## 2. Optional: Automated Server-Side Customer Email Delivery

Every transaction automatically logs a permanent in-app slip and email audit record. To also dispatch live HTML receipt emails directly from Supabase on every sale:

```bash
supabase functions deploy send-slip-email --project-ref xeaomnuvfovjyupeeuit
supabase secrets set RESEND_API_KEY=re_xxxxxxxxx NVIDIA_MARKET_FROM_EMAIL="Nvidia Market <receipts@yourdomain.com>" --project-ref xeaomnuvfovjyupeeuit
```

If the Edge Function secret is not yet configured, the app automatically archives the formatted customer email version and supports 1-tap PDF email delivery directly from the Slip Viewer.

## 3. Database Triggers & Consistency Guarantees

- **`trg_validate_transaction_item`** (`BEFORE INSERT OR UPDATE` on `transaction_items`): Locks the target `products` row (`FOR UPDATE`), verifies sufficient `stock_quantity`, enforces authoritative catalog pricing, and computes `line_total`.
- **`trg_sync_stock_and_totals_on_item`** (`AFTER INSERT OR UPDATE OR DELETE` on `transaction_items`): Atomically deducts/restores `products.stock_quantity` and `products.total_sold`, logs an audit row in `inventory_movements`, recalculates `transactions.subtotal`, `tax_amount`, and `total_amount`, syncs `profiles.lifetime_spend` and `profiles.sales_total`, and refreshes the official slip JSONB snapshot.
- **`trg_auto_generate_transaction_slip`** (`AFTER INSERT` on `transactions`): Automatically creates a sequential `transaction_slips` record (`NVD-YYYY-001001`, etc.) with a SHA-256 verification hash for every single transaction.
- **`trg_auto_archive_slip_email`** (`AFTER INSERT` on `transaction_slips`): Automatically records the customer email accountability ledger entry in `slip_email_dispatches`.
- **`trg_apply_manual_inventory_movement`** (`BEFORE INSERT` on `inventory_movements`): Applies restock, initial, or adjustment deltas to `products.stock_quantity` while preventing negative inventory.
- **`trg_recalculate_custom_build`** (`AFTER INSERT OR UPDATE OR DELETE` on `custom_build_items`): Recomputes `custom_builds.total_price`, `total_wattage`, `total_vram_gb`, `component_count`, and power headroom compatibility notes.

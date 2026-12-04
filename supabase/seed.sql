-- ============================================================================
-- NVIDIA MARKET — Seed Data (Categories, Profiles, Nvidia Hardware & Sample Tx)
-- ============================================================================

INSERT INTO public.categories (id, slug, name, description, svg_key, sort_order) VALUES
  ('11111111-1111-1111-1111-111111111101', 'geforce-rtx', 'GeForce RTX GPUs', 'Blackwell & Ada Lovelace flagship graphics cards for creators & gaming.', 'gpu_rtx', 1),
  ('11111111-1111-1111-1111-111111111102', 'ai-compute', 'AI & Tensor Compute', 'Data-center and workstation GPUs, DGX Spark & Tensor Core accelerators.', 'ai_compute', 2),
  ('11111111-1111-1111-1111-111111111103', 'edge-robotics', 'Jetson & Edge AI', 'Embedded AI supercomputers for autonomous machines & robotics.', 'jetson_edge', 3),
  ('11111111-1111-1111-1111-111111111104', 'workstation-core', 'CPUs & Motherboards', 'Grace Hopper, Threadripper PRO & PCIe 5.0 workstation platforms.', 'motherboard', 4),
  ('11111111-1111-1111-1111-111111111105', 'memory-storage', 'Memory & NVMe', 'ECC DDR5 memory kits & Gen5 NVMe arrays for zero-bottleneck pipelines.', 'memory_nvme', 5),
  ('11111111-1111-1111-1111-111111111106', 'power-cooling', 'Power & Thermal', '1600W Titanium ATX 3.1 PSUs, vapor-chamber & liquid cooling.', 'power_thermal', 6)
ON CONFLICT (slug) DO NOTHING;

INSERT INTO public.profiles (id, full_name, email, phone, company, role, badge_code) VALUES
  ('22222222-2222-2222-2222-222222222201', 'Elena Vance', 'elena.vance@nvidia-market.io', '+1-408-555-0142', 'Nvidia Market Flagship Desk', 'salesperson', 'NV-SLS-009'),
  ('22222222-2222-2222-2222-222222222202', 'Marcus Chen', 'marcus.chen@nvidia-market.io', '+1-408-555-0198', 'Nvidia Enterprise Solutions', 'salesperson', 'NV-SLS-024'),
  ('22222222-2222-2222-2222-222222222203', 'Aria Solis', 'aria@solis-robotics.ai', '+1-415-555-0177', 'Solis Robotics Lab', 'client', ''),
  ('22222222-2222-2222-2222-222222222204', 'Devon Brooks', 'devon@atelier-render.studio', '+1-212-555-0115', 'Atelier 3D Studio', 'client', ''),
  ('22222222-2222-2222-2222-222222222205', 'Kira Takahashi', 'kira@vertex-ml.org', '+1-650-555-0163', 'Vertex Foundation Models', 'client', '')
ON CONFLICT (email) DO NOTHING;

INSERT INTO public.products (
  id, sku, category_id, name, series, architecture, short_tagline, description,
  unit_price, stock_quantity, reorder_threshold, wattage_tdp, vram_gb,
  interface_slot, form_factor, specs, svg_asset_key, last_restocked_at
) VALUES
  (
    '33333333-3333-3333-3333-333333333301',
    'NV-RTX5090-FE',
    '11111111-1111-1111-1111-111111111101',
    'GeForce RTX 5090 Founders Edition',
    'GeForce RTX 50 Series',
    'Blackwell',
    '32GB GDDR7 • 3,352 AI TOPS • Dual-Flow Through',
    'Flagship consumer & creator GPU powered by Nvidia Blackwell architecture, featuring 21,760 CUDA cores, 5th-gen Tensor Cores, and DLSS 4 Multi Frame Generation.',
    1999.00, 14, 4, 575, 32, 'PCIe 5.0 x16', '2-Slot SFF-Ready',
    '{"cuda_cores": 21760, "memory_type": "GDDR7", "bus_width": "512-bit", "ai_tops": 3352}'::jsonb,
    'gpu_rtx', now()
  ),
  (
    '33333333-3333-3333-3333-333333333302',
    'NV-RTX5080-FE',
    '11111111-1111-1111-1111-111111111101',
    'GeForce RTX 5080 Founders Edition',
    'GeForce RTX 50 Series',
    'Blackwell',
    '16GB GDDR7 • 1,801 AI TOPS • Whisper-Quiet Shroud',
    'Engineered for high-refresh 4K rendering, real-time path tracing, and local diffusion workflows with ultra-high bandwidth GDDR7.',
    999.00, 22, 6, 360, 16, 'PCIe 5.0 x16', '2-Slot',
    '{"cuda_cores": 10752, "memory_type": "GDDR7", "bus_width": "256-bit", "ai_tops": 1801}'::jsonb,
    'gpu_rtx', now()
  ),
  (
    '33333333-3333-3333-3333-333333333303',
    'NV-RTX6000-ADA',
    '11111111-1111-1111-1111-111111111102',
    'NVIDIA RTX 6000 Ada Generation',
    'RTX Workstation',
    'Ada Lovelace',
    '48GB ECC GDDR6 • Blower Workstation Reference',
    'Built for multi-GPU enterprise workstations, massive LLM fine-tuning, CAD simulation, and virtual production stages.',
    6800.00, 6, 3, 300, 48, 'PCIe 4.0 x16', 'Dual-Slot Blower',
    '{"cuda_cores": 18176, "memory_type": "GDDR6 ECC", "bus_width": "384-bit", "ai_tops": 1457}'::jsonb,
    'ai_compute', now()
  ),
  (
    '33333333-3333-3333-3333-333333333304',
    'NV-DGX-SPARK',
    '11111111-1111-1111-1111-111111111102',
    'NVIDIA DGX Spark Personal AI Supercomputer',
    'DGX Desktop',
    'Grace Blackwell GB10',
    '128GB Unified Memory • 1 PFLOP FP4 AI',
    'Compact desktop AI supercomputer enabling researchers to prototype, fine-tune, and run 200B-parameter models right at their desk.',
    3999.00, 5, 3, 240, 128, 'Unified NVLink-C2C', 'Compact Desktop',
    '{"ai_pflops": 1.0, "memory_type": "Unified LPDDR5x", "interconnect": "ConnectX-7"}'::jsonb,
    'ai_compute', now()
  ),
  (
    '33333333-3333-3333-3333-333333333305',
    'NV-JETSON-ORIN64',
    '11111111-1111-1111-1111-111111111103',
    'NVIDIA Jetson AGX Orin 64GB Developer Kit',
    'Jetson Orin',
    'Ampere + Arm Cortex-A78AE',
    '275 TOPS INT8 • 64GB 256-bit LPDDR5',
    'Complete edge AI development system for autonomous mobile robots, vision transformers, and industrial inspection pipelines.',
    1999.00, 11, 4, 60, 64, 'Embedded Carrier', 'Mini Edge Box',
    '{"ai_tops": 275, "cpu_cores": 12, "memory_type": "LPDDR5"}'::jsonb,
    'jetson_edge', now()
  ),
  (
    '33333333-3333-3333-3333-333333333306',
    'NV-WRX90-PRO-WS',
    '11111111-1111-1111-1111-111111111104',
    'Studio Pro WRX90E Multi-GPU Workstation Board',
    'Workstation Core',
    'sTR5 PCIe 5.0',
    '7x PCIe 5.0 x16 • Dual 10G LAN • IPMI',
    'Validated multi-GPU workstation motherboard engineered for up to four dual-slot Nvidia GPUs with enterprise BMC management.',
    1299.00, 9, 3, 75, 0, 'sTR5 Workstation', 'EEB',
    '{"pcie_slots": 7, "max_memory_gb": 2048, "lan": "Dual 10GbE"}'::jsonb,
    'motherboard', now()
  ),
  (
    '33333333-3333-3333-3333-333333333307',
    'NV-TR-PRO-7975WX',
    '11111111-1111-1111-1111-111111111104',
    'Ryzen Threadripper PRO 7975WX (32-Core)',
    'Workstation Core',
    'Zen 4 • 128 PCIe 5.0 Lanes',
    '32 Cores / 64 Threads • 8-Channel DDR5',
    'Unlocks full PCIe 5.0 x16 bandwidth across multiple Nvidia RTX GPUs without lane starvation during heavy data loading.',
    3899.00, 7, 2, 350, 0, 'sTR5', 'Desktop/WS CPU',
    '{"cores": 32, "threads": 64, "pcie_lanes": 128}'::jsonb,
    'motherboard', now()
  ),
  (
    '33333333-3333-3333-3333-333333333308',
    'NV-DDR5-256ECC',
    '11111111-1111-1111-1111-111111111105',
    '256GB (4x64GB) DDR5-5600 ECC RDIMM Kit',
    'Studio Memory',
    'DDR5 ECC Registered',
    'Error-Correcting 8-Channel Ready • 5600 MT/s',
    'High-capacity registered ECC memory kit tailored for dataset caching and multi-GPU workstation stability.',
    1149.00, 18, 5, 25, 0, 'DIMM RDIMM', 'DDR5 Kit',
    '{"capacity_gb": 256, "speed_mts": 5600, "ecc": true}'::jsonb,
    'memory_nvme', now()
  ),
  (
    '33333333-3333-3333-3333-333333333309',
    'NV-GEN5-NVME-8TB',
    '11111111-1111-1111-1111-111111111105',
    '8TB Enterprise PCIe 5.0 NVMe SSD',
    'Studio Storage',
    'PCIe Gen5 x4',
    '14,200 MB/s Read • DirectStorage Ready',
    'Ultra-fast NVMe storage tuned for Nvidia Magnum IO GPUDirect Storage and rapid model checkpoint streaming.',
    899.00, 20, 5, 12, 0, 'M.2 2280 Gen5', 'NVMe M.2',
    '{"capacity_tb": 8, "read_mbps": 14200, "gpudirect": true}'::jsonb,
    'memory_nvme', now()
  ),
  (
    '33333333-3333-3333-3333-333333333310',
    'NV-PSU-1600TI',
    '11111111-1111-1111-1111-111111111106',
    '1600W 80+ Titanium ATX 3.1 Dual-12V-2x6 PSU',
    'Precision Power',
    'ATX 3.1 / PCIe 5.1',
    'Dual Native 12V-2x6 • 94% Efficiency',
    'Industrial-grade titanium power supply featuring dual native 600W 12V-2x6 cables for dual-GPU Blackwell rigs.',
    489.00, 15, 4, 0, 0, 'ATX 3.1', 'ATX Power',
    '{"psu_capacity_w": 1600, "efficiency": "80+ Titanium", "native_12v_2x6": 2}'::jsonb,
    'power_thermal', now()
  ),
  (
    '33333333-3333-3333-3333-333333333311',
    'NV-CHASSIS-AIRFLOW',
    '11111111-1111-1111-1111-111111111106',
    'Nvidia Studio Anodized Workstation Chassis + 360 AIO',
    'Precision Thermal',
    'High-Static Airflow',
    'Machined Aluminum • 360mm Copper Loop',
    'Clean architectural workstation enclosure engineered for laminar GPU intake and quiet sustained thermal headroom.',
    429.00, 3, 4, 30, 0, 'EEB / ATX', 'Full Tower',
    '{"radiator_mm": 360, "max_gpu_mm": 420, "material": "Anodized Aluminum"}'::jsonb,
    'power_thermal', now()
  )
ON CONFLICT (sku) DO NOTHING;

-- Create one initial sample transaction using the stored procedure so triggers fire & generate Slip #1!
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM public.transactions) THEN
    PERFORM public.create_sale_transaction(
      '22222222-2222-2222-2222-222222222203'::uuid, -- Aria Solis
      '22222222-2222-2222-2222-222222222201'::uuid, -- Elena Vance
      '[
        {"product_id": "33333333-3333-3333-3333-333333333301", "quantity": 1},
        {"product_id": "33333333-3333-3333-3333-333333333310", "quantity": 1}
      ]'::jsonb,
      'corporate_po',
      0.00,
      NULL,
      'direct_sale',
      'Initial lab GPU workstation upgrade'
    );
  END IF;
END $$;

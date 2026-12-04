import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/app_theme.dart';

String _hex(Color c) {
  final r = (c.r * 255).round().toRadixString(16).padLeft(2, '0');
  final g = (c.g * 255).round().toRadixString(16).padLeft(2, '0');
  final b = (c.b * 255).round().toRadixString(16).padLeft(2, '0');
  return '#$r$g$b';
}

/// Architectural chamfered silicon-die & optical-vortex emblem for Nvidia Market.
/// Engineered with multi-layered die pins, faceted prism blades, and an active core.
class NvidiaMarketLogoSvg extends StatelessWidget {
  const NvidiaMarketLogoSvg({super.key, this.size = 36});

  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final green = _hex(p.signalGreen);
    final greenBright = p.isDark ? '#A8F028' : '#8CE000';
    final greenDeep = _hex(p.signalGreenDeep);
    final chassis = p.isDark ? '#141914' : '#111611';
    final bevel = p.isDark ? '#2B352A' : '#252E24';
    final core = '#FFFFFF';

    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 72 72">
  <!-- Chamfered Octagonal Silicon Die Base -->
  <polygon points="14,4 58,4 68,14 68,58 58,68 14,68 4,58 4,14"
           fill="$chassis" stroke="$bevel" stroke-width="2"/>
  <!-- Inner Precision Die Trace Frame -->
  <polygon points="16,8 56,8 64,16 64,56 56,64 16,64 8,56 8,16"
           fill="none" stroke="$green" stroke-width="1.1" opacity="0.45"/>

  <!-- Die Contact Pins (Top, Bottom, Left, Right) -->
  <g fill="$green" opacity="0.85">
    <rect x="22" y="2" width="4" height="4"/>
    <rect x="34" y="2" width="4" height="4"/>
    <rect x="46" y="2" width="4" height="4"/>
    <rect x="22" y="66" width="4" height="4"/>
    <rect x="34" y="66" width="4" height="4"/>
    <rect x="46" y="66" width="4" height="4"/>
    <rect x="2" y="22" width="4" height="4"/>
    <rect x="2" y="46" width="4" height="4"/>
    <rect x="66" y="22" width="4" height="4"/>
    <rect x="66" y="46" width="4" height="4"/>
  </g>

  <!-- Corner Alignment Crosshairs -->
  <path d="M12 18 L12 12 L18 12 M54 12 L60 12 L60 18 M12 54 L12 60 L18 60 M54 60 L60 60 L60 54"
        fill="none" stroke="$greenBright" stroke-width="1.6"/>

  <!-- Faceted Optical Vortex / Precision Silicon Iris -->
  <path d="M15 36 L25 22 L43 22 L36 30 L26 30 L21 36 L27 44 L43 44 L51 34 L57 36 L46 50 L24 50 Z"
        fill="$green"/>
  <path d="M23 36 L30 27 L48 27 L57 36 L49 46 L35 46 L40 40 L47 40 L50 36 L44 31 L32 31 L27 36 Z"
        fill="$greenBright" opacity="0.92"/>
  <path d="M36 18 L51 24 L46 30 L36 25 Z" fill="$greenDeep" opacity="0.9"/>

  <!-- Central Diamond Silicon Core -->
  <polygon points="36,30 42,36 36,42 30,36" fill="$chassis" stroke="$greenBright" stroke-width="1.5"/>
  <circle cx="36" cy="36" r="2.2" fill="$core"/>
</svg>
''';

    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// Standout brand lockup combining the chamfered die emblem and crisp typography.
class NvidiaMarketBrandLockup extends StatelessWidget {
  const NvidiaMarketBrandLockup({
    super.key,
    this.logoSize = 36,
    this.subtitle,
    this.compact = false,
  });

  final double logoSize;
  final String? subtitle;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (logoSize > 0) ...[
          NvidiaMarketLogoSvg(size: logoSize),
          SizedBox(width: compact ? 8 : 10),
        ],
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'NVIDIA',
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: compact ? 14 : 15,
                        letterSpacing: 1.0,
                        color: p.inkPrimary,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: p.signalGreen,
                        borderRadius: BorderRadius.circular(2),
                      ),
                      child: Text(
                        'MARKET',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: compact ? 9.5 : 10.5,
                          letterSpacing: 0.9,
                          color: p.isDark ? const Color(0xFF0C0F0C) : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: p.signalGreenDeep,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Bespoke architectural hardware illustrations keyed by product category/asset key.
class ProductHardwareSvg extends StatelessWidget {
  const ProductHardwareSvg({
    super.key,
    required this.assetKey,
    this.width = 96,
    this.height = 68,
  });

  final String assetKey;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final green = _hex(p.signalGreen);
    final ink = _hex(p.inkPrimary);
    final muted = _hex(p.inkMuted);
    final surface = _hex(p.surfaceElevated);
    final card = _hex(p.surfaceCard);

    final String svg;
    switch (assetKey) {
      case 'ai_compute':
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <polygon points="14,14 110,14 110,66 104,70 10,70 10,18" fill="$ink"/>
  <rect x="16" y="20" width="88" height="44" rx="2" fill="$surface" opacity="0.16"/>
  <g stroke="$muted" stroke-width="2" opacity="0.65">
    <line x1="26" y1="22" x2="26" y2="62"/>
    <line x1="35" y1="22" x2="35" y2="62"/>
    <line x1="44" y1="22" x2="44" y2="62"/>
    <line x1="76" y1="22" x2="76" y2="62"/>
    <line x1="85" y1="22" x2="85" y2="62"/>
    <line x1="94" y1="22" x2="94" y2="62"/>
  </g>
  <rect x="48" y="26" width="24" height="32" rx="2" fill="$green"/>
  <rect x="53" y="31" width="14" height="22" rx="1" fill="$ink"/>
  <polygon points="60,36 65,42 60,48 55,42" fill="$green"/>
  <rect x="20" y="66" width="24" height="3" fill="$green"/>
</svg>
''';
      case 'jetson_edge':
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <polygon points="28,14 96,14 96,64 90,68 24,68 24,18" fill="$ink"/>
  <rect x="30" y="20" width="60" height="36" rx="2" fill="$surface" opacity="0.18"/>
  <polygon points="60,24 73,31 73,45 60,52 47,45 47,31" fill="none" stroke="$green" stroke-width="2.2"/>
  <polygon points="60,30 67,34 67,42 60,46 53,42 53,34" fill="$green"/>
  <circle cx="60" cy="38" r="2.2" fill="$card"/>
  <g fill="$green">
    <rect x="34" y="60" width="8" height="3"/>
    <rect x="46" y="60" width="8" height="3"/>
    <rect x="58" y="60" width="8" height="3"/>
  </g>
  <rect x="80" y="24" width="4" height="4" fill="$green"/>
</svg>
''';
      case 'motherboard':
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <rect x="20" y="8" width="80" height="68" rx="3" fill="$ink"/>
  <rect x="33" y="16" width="25" height="25" rx="2" fill="$green"/>
  <rect x="38" y="21" width="15" height="15" rx="1" fill="$ink"/>
  <g fill="$muted" opacity="0.85">
    <rect x="66" y="14" width="4" height="28"/>
    <rect x="73" y="14" width="4" height="28"/>
    <rect x="80" y="14" width="4" height="28"/>
    <rect x="87" y="14" width="4" height="28"/>
  </g>
  <rect x="28" y="48" width="64" height="5" fill="$green"/>
  <rect x="28" y="57" width="64" height="5" fill="$muted" opacity="0.7"/>
  <rect x="28" y="66" width="46" height="4" fill="$muted" opacity="0.5"/>
</svg>
''';
      case 'memory_nvme':
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <rect x="16" y="18" width="88" height="20" rx="2" fill="$ink"/>
  <rect x="22" y="22" width="76" height="4" fill="$green"/>
  <g fill="$muted" opacity="0.75">
    <rect x="24" y="31" width="12" height="5"/>
    <rect x="40" y="31" width="12" height="5"/>
    <rect x="56" y="31" width="12" height="5"/>
    <rect x="72" y="31" width="12" height="5"/>
  </g>
  <rect x="22" y="48" width="76" height="20" rx="2" fill="$ink"/>
  <rect x="28" y="54" width="38" height="8" fill="$surface" opacity="0.25"/>
  <rect x="72" y="54" width="18" height="8" fill="$green"/>
</svg>
''';
      case 'power_thermal':
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <rect x="18" y="14" width="84" height="56" rx="3" fill="$ink"/>
  <circle cx="48" cy="42" r="18" fill="none" stroke="$muted" stroke-width="2.2"/>
  <circle cx="48" cy="42" r="11" fill="none" stroke="$green" stroke-width="2" stroke-dasharray="6 3"/>
  <circle cx="48" cy="42" r="3.5" fill="$green"/>
  <path d="M80 26 L73 42 L81 42 L75 58 L89 39 L81 39 Z" fill="$green"/>
</svg>
''';
      case 'gpu_rtx':
      default:
        svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 84">
  <polygon points="10,18 106,18 110,22 110,64 10,64" fill="$ink"/>
  <path d="M22 20 L42 62 M98 20 L78 62" stroke="$muted" stroke-width="1.8" opacity="0.45"/>
  <circle cx="38" cy="41" r="15" fill="$surface" opacity="0.16"/>
  <circle cx="38" cy="41" r="14" fill="none" stroke="$muted" stroke-width="1.8"/>
  <circle cx="38" cy="41" r="4" fill="$green"/>
  <circle cx="82" cy="41" r="15" fill="$surface" opacity="0.16"/>
  <circle cx="82" cy="41" r="14" fill="none" stroke="$green" stroke-width="2.2"/>
  <circle cx="82" cy="41" r="4" fill="$green"/>
  <rect x="46" y="64" width="44" height="4" fill="$green"/>
  <rect x="14" y="23" width="3" height="36" fill="$green"/>
</svg>
''';
    }

    return SvgPicture.string(svg, width: width, height: height);
  }
}

/// Interactive Rig Builder schematic topology SVG with sharp silicon bus nodes.
class RigTopologySvg extends StatelessWidget {
  const RigTopologySvg({
    super.key,
    required this.hasGpu,
    required this.hasCpuBoard,
    required this.hasMemoryStorage,
    required this.hasPowerThermal,
  });

  final bool hasGpu;
  final bool hasCpuBoard;
  final bool hasMemoryStorage;
  final bool hasPowerThermal;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final green = _hex(p.signalGreen);
    final muted = _hex(p.borderHairline);
    final ink = _hex(p.inkPrimary);
    final sub = _hex(p.inkSecondary);
    final card = _hex(p.surfaceCard);

    final cGpu = hasGpu ? green : muted;
    final cBoard = hasCpuBoard ? green : muted;
    final cMem = hasMemoryStorage ? green : muted;
    final cPsu = hasPowerThermal ? green : muted;

    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 360 116">
  <rect x="2" y="2" width="356" height="112" rx="4" fill="$card" stroke="$muted" stroke-width="1.4"/>
  <!-- Bus Traces -->
  <path d="M94 58 L142 58 M218 58 L266 58 M180 32 L180 40 M180 76 L180 84"
        stroke="$green" stroke-width="1.8" opacity="0.55"/>
  <!-- GPU Node -->
  <rect x="16" y="34" width="78" height="48" rx="3" fill="$card" stroke="$cGpu" stroke-width="2.2"/>
  <rect x="16" y="34" width="4" height="48" fill="$cGpu"/>
  <text x="30" y="55" font-family="sans-serif" font-size="10" font-weight="700" fill="$ink">GPU</text>
  <text x="30" y="67" font-family="sans-serif" font-size="8" fill="$sub">${hasGpu ? 'READY' : 'EMPTY'}</text>

  <!-- Core Board Node -->
  <rect x="142" y="40" width="76" height="36" rx="3" fill="$card" stroke="$cBoard" stroke-width="2.2"/>
  <text x="180" y="56" text-anchor="middle" font-family="sans-serif" font-size="10" font-weight="700" fill="$ink">CORE BUS</text>
  <text x="180" y="68" text-anchor="middle" font-family="sans-serif" font-size="8" fill="$sub">${hasCpuBoard ? 'LINKED' : 'OPTIONAL'}</text>

  <!-- Memory & NVMe Top Chip -->
  <rect x="132" y="10" width="96" height="22" rx="3" fill="$card" stroke="$cMem" stroke-width="1.8"/>
  <text x="180" y="24" text-anchor="middle" font-family="sans-serif" font-size="8.5" font-weight="600" fill="$ink">RAM / NVMe</text>

  <!-- Power & Thermal Bottom Chip -->
  <rect x="126" y="84" width="108" height="22" rx="3" fill="$card" stroke="$cPsu" stroke-width="1.8"/>
  <text x="180" y="98" text-anchor="middle" font-family="sans-serif" font-size="8.5" font-weight="600" fill="$ink">POWER / THERMAL</text>

  <!-- Output Slip Node -->
  <rect x="266" y="34" width="78" height="48" rx="3" fill="$card" stroke="$green" stroke-width="2"/>
  <rect x="340" y="34" width="4" height="48" fill="$green"/>
  <text x="303" y="55" text-anchor="middle" font-family="sans-serif" font-size="10" font-weight="700" fill="$ink">SLIP + MAIL</text>
  <text x="303" y="67" text-anchor="middle" font-family="sans-serif" font-size="8" fill="$green">DUAL AUDIT</text>
</svg>
''';

    return SvgPicture.string(svg, height: 112);
  }
}

/// Official Precision Authenticity Seal SVG for Transaction Slips.
class SlipAuthenticitySealSvg extends StatelessWidget {
  const SlipAuthenticitySealSvg({super.key, this.size = 54, this.isVoided = false});

  final double size;
  final bool isVoided;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final accent = _hex(isVoided ? p.crimsonAlert : p.signalGreen);
    final deep = _hex(isVoided ? p.crimsonAlert : p.signalGreenDeep);

    final svg = isVoided
        ? '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 80">
  <polygon points="16,6 64,6 74,16 74,64 64,74 16,74 6,64 6,16"
           fill="none" stroke="$accent" stroke-width="2.4" stroke-dasharray="5 3"/>
  <circle cx="40" cy="40" r="25" fill="none" stroke="$deep" stroke-width="1.4" opacity="0.7"/>
  <path d="M29 29 L51 51 M51 29 L29 51" stroke="$accent" stroke-width="4" stroke-linecap="square"/>
</svg>
'''
        : '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 80">
  <polygon points="16,6 64,6 74,16 74,64 64,74 16,74 6,64 6,16"
           fill="none" stroke="$accent" stroke-width="2.2" stroke-dasharray="4 2"/>
  <circle cx="40" cy="40" r="25" fill="none" stroke="$deep" stroke-width="1.3" opacity="0.65"/>
  <path d="M27 41 L36 50 L54 30" fill="none" stroke="$accent" stroke-width="4" stroke-linecap="square" stroke-linejoin="miter"/>
</svg>
''';

    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// Deterministic 2D Cryptographic Matrix Verification Grid derived from slip hash.
class SlipVerificationMatrixSvg extends StatelessWidget {
  const SlipVerificationMatrixSvg({
    super.key,
    required this.seed,
    this.size = 56,
  });

  final String seed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = _hex(p.slipInk);
    final green = _hex(p.signalGreen);

    const grid = 7;
    const cell = 7.0;
    final rects = StringBuffer();
    var bitAcc = 0x5A5A;
    for (var i = 0; i < seed.length; i++) {
      bitAcc = ((bitAcc << 5) - bitAcc + seed.codeUnitAt(i)) & 0xFFFFFFFF;
    }

    for (var r = 0; r < grid; r++) {
      for (var c = 0; c < grid; c++) {
        // Finder corners
        final isCorner =
            (r < 2 && c < 2) || (r < 2 && c >= grid - 2) || (r >= grid - 2 && c < 2);
        final v = ((bitAcc >> ((r * grid + c) % 24)) ^ (r * 7 + c * 13)) & 1;
        if (isCorner || v == 1) {
          final color = (r == 3 && c == 3) || isCorner ? green : ink;
          rects.write(
            '<rect x="${(c * cell + 2).toStringAsFixed(1)}" y="${(r * cell + 2).toStringAsFixed(1)}" width="5.8" height="5.8" fill="$color"/>',
          );
        }
      }
    }

    final total = grid * cell + 4;
    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${total.toInt()} ${total.toInt()}">
  $rects
</svg>
''';

    return SvgPicture.string(svg, width: size, height: size);
  }
}

/// Deterministic geometric vector barcode generated from a slip number.
class SlipBarcodeSvg extends StatelessWidget {
  const SlipBarcodeSvg({
    super.key,
    required this.code,
    this.width = 180,
    this.height = 34,
  });

  final String code;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final ink = _hex(p.slipInk);

    final bars = StringBuffer();
    double x = 2;
    for (int i = 0; i < code.length; i++) {
      final charCode = code.codeUnitAt(i);
      final w1 = (charCode % 3) + 1.4;
      final gap = ((charCode ~/ 3) % 2) + 1.5;
      final w2 = ((charCode ~/ 5) % 2) + 1.2;
      bars.write('<rect x="${x.toStringAsFixed(1)}" y="2" width="${w1.toStringAsFixed(1)}" height="30" fill="$ink"/>');
      x += w1 + gap;
      bars.write('<rect x="${x.toStringAsFixed(1)}" y="2" width="${w2.toStringAsFixed(1)}" height="30" fill="$ink"/>');
      x += w2 + 2.0;
    }

    final svg = '''
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${x.ceil()} 34" preserveAspectRatio="none">
  $bars
</svg>
''';

    return SvgPicture.string(svg, width: width, height: height, fit: BoxFit.fill);
  }
}

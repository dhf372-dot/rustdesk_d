import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/consts.dart';

// Soft blue-gray / blue-purple legacy fallbacks for callers using static constants.
const Color kUuAccent = Color(0xFF6C8CFF);
const Color kUuAccentSoft = Color(0x336C8CFF);
const Color kUuBgDeep = Color(0xFF23293F);
const Color kUuSidebarBg = Color(0xFF282F48);
const Color kUuCardBg = Color(0xE0303856);
const Color kUuToolbarBg = Color(0xE82D3552);
const Color kUuPopoverBg = Color(0xF5313958);
const Color kUuBorder = Color(0x2ACBD5E1);
const Color kUuTextPrimary = Color(0xFFF1F5FF);
const Color kUuTextMuted = Color(0xFFB4C0DF);
const Color kUuOnlineGreen = Color(0xFF34D399);
const Color kUuWarnAmber = Color(0xFFFBBF24);

class UuPalette {
  final Color bgMain;
  final Color bgSidebar;
  final Color cardBg;
  final Color panelBg;
  final Color popoverBg;
  final Color surfaceTint;
  final Color border;
  final Color textPrimary;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color statusPillBg;
  final Color statusPillBorder;
  final Color statusPillText;
  final List<Color> heroGradient;

  const UuPalette({
    required this.bgMain,
    required this.bgSidebar,
    required this.cardBg,
    required this.panelBg,
    required this.popoverBg,
    required this.surfaceTint,
    required this.border,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.statusPillBg,
    required this.statusPillBorder,
    required this.statusPillText,
    required this.heroGradient,
  });

  static const UuPalette light = UuPalette(
    bgMain: Color(0xFFF3F6FB),
    bgSidebar: Color(0xFFEDF2FA),
    cardBg: Color(0xEBFFFFFF),
    panelBg: Color(0xEBF8FAFF),
    popoverBg: Color(0xF7FFFFFF),
    surfaceTint: Color(0x0D1E293B),
    border: Color(0x1A1E293B),
    textPrimary: Color(0xFF1E293B),
    textMuted: Color(0xFF64748B),
    accent: Color(0xFF3B82F6),
    accentSoft: Color(0x1F3B82F6),
    statusPillBg: Color(0x6BFFFFFF),
    statusPillBorder: Color(0x241E293B),
    statusPillText: Color(0xFF1E293B),
    heroGradient: <Color>[
      Color(0xFF3B82F6),
      Color(0xFF6366F1),
      Color(0xFF4F46E5),
    ],
  );

  // Soft blue-gray / blue-purple dark theme (comfortable contrast without heavy black).
  static const UuPalette dark = UuPalette(
    bgMain: Color(0xFF23293F),
    bgSidebar: Color(0xFF282F48),
    cardBg: Color(0xE0303856),
    panelBg: Color(0xE82D3552),
    popoverBg: Color(0xF5313958),
    surfaceTint: Color(0x18FFFFFF),
    border: Color(0x2ACBD5E1),
    textPrimary: Color(0xFFF1F5FF),
    textMuted: Color(0xFFB4C0DF),
    accent: Color(0xFF6C8CFF),
    accentSoft: Color(0x336C8CFF),
    statusPillBg: Color(0x7023293F),
    statusPillBorder: Color(0x2ECBD5E1),
    statusPillText: Color(0xFFF1F5FF),
    heroGradient: <Color>[
      Color(0xFF5B7CFA),
      Color(0xFF6D5DF6),
      Color(0xFF3D456E),
    ],
  );

  static UuPalette of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

enum UuQualityTier {
  smooth,
  hd,
  uhd,
  original,
}

class UuQualityTierMeta {
  final UuQualityTier tier;
  final String label;
  final String desc;
  final String qualityMode;
  final int customValue;
  final bool enableI444;

  const UuQualityTierMeta({
    required this.tier,
    required this.label,
    required this.desc,
    required this.qualityMode,
    required this.customValue,
    required this.enableI444,
  });
}

const List<UuQualityTierMeta> kUuQualityTiers = [
  UuQualityTierMeta(
    tier: UuQualityTier.smooth,
    label: '流畅',
    desc: '~5M · 弱网应急',
    qualityMode: kRemoteImageQualityLow,
    customValue: 30,
    enableI444: false,
  ),
  UuQualityTierMeta(
    tier: UuQualityTier.hd,
    label: '高清',
    desc: '~10M · 轻度办公',
    qualityMode: kRemoteImageQualityBalanced,
    customValue: 60,
    enableI444: false,
  ),
  UuQualityTierMeta(
    tier: UuQualityTier.uhd,
    label: '超清',
    desc: '~22M · 推荐 · 切窗不糊',
    qualityMode: kRemoteImageQualityCustom,
    customValue: 120,
    enableI444: false,
  ),
  UuQualityTierMeta(
    tier: UuQualityTier.original,
    label: '原画 · 真彩',
    desc: '~35M+ · 4:4:4 锐利文字',
    qualityMode: kRemoteImageQualityCustom,
    customValue: 250,
    enableI444: true,
  ),
];

const List<int> kUuFpsTiers = <int>[30, 60, 90, 120];

String uuFpsTierDesc(int fps) {
  switch (fps) {
    case 30:
      return '办公省流';
    case 60:
      return '流畅推荐';
    case 90:
      return '高刷流畅';
    case 120:
      return '满血高刷';
    default:
      return '';
  }
}

class UuGlassBox extends StatelessWidget {
  final Widget child;
  final double borderRadius;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? padding;
  final double blurSigma;

  const UuGlassBox({
    Key? key,
    required this.child,
    this.borderRadius = 12,
    this.color,
    this.borderColor,
    this.padding,
    this.blurSigma = 16,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final palette = UuPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? palette.cardBg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? palette.border,
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

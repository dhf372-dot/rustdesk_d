import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/consts.dart';

const Color kUuAccent = Color(0xFF2F7CF6);
const Color kUuAccentSoft = Color(0x282F7CF6);
const Color kUuBgDeep = Color(0xFF0B0F1A);
const Color kUuSidebarBg = Color(0xFF0E1422);
const Color kUuCardBg = Color(0xFF141B2D);
const Color kUuToolbarBg = Color(0xCC101726);
const Color kUuPopoverBg = Color(0xEB101726);
const Color kUuBorder = Color(0x1EFFFFFF);
const Color kUuTextPrimary = Color(0xFFF1F5F9);
const Color kUuTextMuted = Color(0xFF94A3B8);
const Color kUuOnlineGreen = Color(0xFF34D399);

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
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: color ?? kUuCardBg.withOpacity(0.82),
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: borderColor ?? kUuBorder,
              width: 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

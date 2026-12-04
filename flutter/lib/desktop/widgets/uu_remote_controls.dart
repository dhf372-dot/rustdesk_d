import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/shared_state.dart';
import 'package:flutter_hbb/common/widgets/dialog.dart';
import 'package:flutter_hbb/common/widgets/toolbar.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/widgets/uu_style.dart';
import 'package:flutter_hbb/models/model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:get/get.dart';

RelativeRect? _menuPositionBelow(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
  if (box == null || overlay == null) return null;
  final offset = box.localToGlobal(Offset.zero, ancestor: overlay);
  return RelativeRect.fromRect(
    Rect.fromLTWH(offset.dx, offset.dy + box.size.height + 6, box.size.width, 0),
    Offset.zero & overlay.size,
  );
}

class UuTelemetryPill extends StatelessWidget {
  final FFI ffi;

  const UuTelemetryPill({Key? key, required this.ffi}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: ffi.qualityMonitorModel,
      builder: (context, _) {
        final data = ffi.qualityMonitorModel.data;
        final parts = <String>[];
        if (data.delay != null && data.delay!.isNotEmpty) {
          parts.add('${data.delay}ms');
        }
        if (data.speed != null && data.speed!.isNotEmpty) {
          parts.add(data.speed!);
        }
        if (data.fps != null && data.fps!.isNotEmpty) {
          parts.add('${data.fps}fps');
        }
        final text = parts.isEmpty ? '直连' : parts.join(' · ');

        return Container(
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.28),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kUuBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: const BoxDecoration(
                  color: kUuOnlineGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  color: kUuTextPrimary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class UuQualityTierButton extends StatefulWidget {
  final String id;
  final FFI ffi;

  const UuQualityTierButton({
    Key? key,
    required this.id,
    required this.ffi,
  }) : super(key: key);

  @override
  State<UuQualityTierButton> createState() => _UuQualityTierButtonState();
}

class _UuQualityTierButtonState extends State<UuQualityTierButton> {
  String _currentLabel = '超清';
  UuQualityTier? _activeTier;

  @override
  void initState() {
    super.initState();
    _syncFromSession();
  }

  Future<void> _syncFromSession() async {
    final sid = widget.ffi.sessionId;
    final mode = await bind.sessionGetImageQuality(sessionId: sid) ?? '';
    final custom = await bind.sessionGetCustomImageQuality(sessionId: sid);
    final i444 = bind.sessionGetToggleOptionSync(sessionId: sid, arg: kOptionI444);

    UuQualityTier? matched;
    String label = '超清';
    if (mode == kRemoteImageQualityLow) {
      matched = UuQualityTier.smooth;
      label = '流畅';
    } else if (mode == kRemoteImageQualityBalanced) {
      matched = UuQualityTier.hd;
      label = '高清';
    } else if (mode == kRemoteImageQualityBest) {
      matched = UuQualityTier.uhd;
      label = '超清';
    } else if (mode == kRemoteImageQualityCustom) {
      final val = (custom != null && custom.isNotEmpty) ? custom[0] : 120;
      if (i444 || val >= 200) {
        matched = UuQualityTier.original;
        label = '原画·真彩';
      } else if (val >= 90) {
        matched = UuQualityTier.uhd;
        label = '超清';
      } else if (val >= 50) {
        matched = UuQualityTier.hd;
        label = '高清';
      } else {
        matched = UuQualityTier.smooth;
        label = '流畅';
      }
    }

    if (mounted) {
      setState(() {
        _activeTier = matched;
        _currentLabel = label;
      });
    }
  }

  Future<void> _applyTier(UuQualityTierMeta meta) async {
    final sid = widget.ffi.sessionId;
    await bind.sessionSetImageQuality(sessionId: sid, value: meta.qualityMode);
    if (meta.qualityMode == kRemoteImageQualityCustom) {
      await bind.sessionSetCustomImageQuality(
        sessionId: sid,
        value: meta.customValue,
      );
    }

    final pi = widget.ffi.ffiModel.pi;
    final codecFormat = widget.ffi.qualityMonitorModel.data.codecFormat;
    if (versionCmp(pi.version, '1.2.4') >= 0 &&
        (codecFormat == 'AV1' || codecFormat == 'VP9')) {
      final currentI444 =
          bind.sessionGetToggleOptionSync(sessionId: sid, arg: kOptionI444);
      if (currentI444 != meta.enableI444) {
        await bind.sessionToggleOption(sessionId: sid, value: kOptionI444);
        bind.sessionChangePreferCodec(sessionId: sid);
      }
    }

    if (mounted) {
      setState(() {
        _activeTier = meta.tier;
        _currentLabel = meta.label;
      });
    }
  }

  Future<void> _openMenu() async {
    final position = _menuPositionBelow(context);
    if (position == null) return;

    final items = <PopupMenuEntry<String>>[
      ...kUuQualityTiers.map((meta) {
        final selected = _activeTier == meta.tier;
        return PopupMenuItem<String>(
          value: meta.tier.name,
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    meta.label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? kUuAccent : kUuTextPrimary,
                    ),
                  ),
                  Text(
                    meta.desc,
                    style: const TextStyle(
                      fontSize: 12,
                      color: kUuTextMuted,
                    ),
                  ),
                ],
              ),
              if (selected)
                const Icon(Icons.check_rounded, size: 16, color: kUuAccent),
            ],
          ),
        );
      }),
      const PopupMenuItem<String>(
        enabled: false,
        height: 8,
        padding: EdgeInsets.zero,
        child: Divider(height: 1, color: kUuBorder),
      ),
      const PopupMenuItem<String>(
        value: 'custom_dialog',
        height: 36,
        child: Row(
          children: [
            Icon(Icons.tune_rounded, size: 15, color: kUuTextMuted),
            SizedBox(width: 8),
            Text(
              '自定义码率 / 高级…',
              style: TextStyle(fontSize: 12, color: kUuTextPrimary),
            ),
          ],
        ),
      ),
    ];

    final picked = await showMenu<String>(
      context: context,
      position: position,
      color: kUuPopoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kUuBorder),
      ),
      items: items,
    );
    if (picked == null) return;

    if (picked == 'custom_dialog') {
      await bind.sessionSetImageQuality(
        sessionId: widget.ffi.sessionId,
        value: kRemoteImageQualityCustom,
      );
      customImageQualityDialog(widget.ffi.sessionId, widget.id, widget.ffi);
      return;
    }

    final meta = kUuQualityTiers.firstWhere((e) => e.tier.name == picked);
    await _applyTier(meta);
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '画质分级',
      child: InkWell(
        onTap: _openMenu,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kUuBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '画质: ',
                style: TextStyle(fontSize: 12, color: kUuTextMuted),
              ),
              Text(
                _currentLabel,
                style: const TextStyle(
                  fontSize: 12,
                  color: kUuAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.arrow_drop_down, size: 16, color: kUuTextMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class UuFpsTierButton extends StatefulWidget {
  final String id;
  final FFI ffi;

  const UuFpsTierButton({
    Key? key,
    required this.id,
    required this.ffi,
  }) : super(key: key);

  @override
  State<UuFpsTierButton> createState() => _UuFpsTierButtonState();
}

class _UuFpsTierButtonState extends State<UuFpsTierButton> {
  int _fps = 60;

  @override
  void initState() {
    super.initState();
    _loadFps();
  }

  Future<void> _loadFps() async {
    final raw = await bind.sessionGetOption(
      sessionId: widget.ffi.sessionId,
      arg: 'custom-fps',
    );
    final parsed = int.tryParse(raw ?? '');
    if (parsed != null && parsed > 0 && mounted) {
      setState(() => _fps = parsed);
    }
  }

  Future<void> _applyFps(int selectedFps) async {
    final sid = widget.ffi.sessionId;
    final mode = await bind.sessionGetImageQuality(sessionId: sid);
    if (mode != kRemoteImageQualityCustom) {
      final existing = await bind.sessionGetCustomImageQuality(sessionId: sid);
      await bind.sessionSetImageQuality(
        sessionId: sid,
        value: kRemoteImageQualityCustom,
      );
      if (existing == null || existing.isEmpty) {
        await bind.sessionSetCustomImageQuality(sessionId: sid, value: 120);
      }
    }
    await bind.sessionSetCustomFps(sessionId: sid, fps: selectedFps);
    if (mounted) {
      setState(() => _fps = selectedFps);
    }
  }

  Future<void> _openMenu() async {
    final position = _menuPositionBelow(context);
    if (position == null) return;

    final picked = await showMenu<int>(
      context: context,
      position: position,
      color: kUuPopoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kUuBorder),
      ),
      items: kUuFpsTiers.map((fps) {
        final selected = _fps == fps;
        return PopupMenuItem<int>(
          value: fps,
          height: 38,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '$fps fps',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? kUuAccent : kUuTextPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                uuFpsTierDesc(fps),
                style: const TextStyle(fontSize: 12, color: kUuTextMuted),
              ),
            ],
          ),
        );
      }).toList(),
    );

    if (picked != null) {
      await _applyFps(picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: '帧率上限',
      child: InkWell(
        onTap: _openMenu,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kUuBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '帧率: ',
                style: TextStyle(fontSize: 12, color: kUuTextMuted),
              ),
              Text(
                '$_fps',
                style: const TextStyle(
                  fontSize: 12,
                  color: kUuAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              const Icon(Icons.arrow_drop_down, size: 16, color: kUuTextMuted),
            ],
          ),
        ),
      ),
    );
  }
}

class UuPrivacyToggleButton extends StatelessWidget {
  final String id;
  final FFI ffi;

  const UuPrivacyToggleButton({
    Key? key,
    required this.id,
    required this.ffi,
  }) : super(key: key);

  Future<void> _onTap(BuildContext context, RxString privacyModeState) async {
    final items = toolbarPrivacyMode(privacyModeState, context, id, ffi);
    if (items.isEmpty) {
      BotToast.showText(text: '当前被控端未启用或不支持隐私模式');
      return;
    }
    if (privacyModeState.isNotEmpty) {
      final activeItem = items.firstWhere(
        (item) => item.value,
        orElse: () => items.first,
      );
      activeItem.onChanged?.call(false);
      return;
    }
    if (items.length == 1) {
      items.first.onChanged?.call(true);
      return;
    }

    final position = _menuPositionBelow(context);
    if (position == null) {
      items.last.onChanged?.call(true);
      return;
    }

    final picked = await showMenu<int>(
      context: context,
      position: position,
      color: kUuPopoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: kUuBorder),
      ),
      items: List<PopupMenuEntry<int>>.generate(items.length, (i) {
        final isRecommendedMode2 = i == items.length - 1;
        return PopupMenuItem<int>(
          value: i,
          height: 40,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              DefaultTextStyle.merge(
                style: const TextStyle(fontSize: 12, color: kUuTextPrimary),
                child: items[i].child,
              ),
              if (isRecommendedMode2) ...[
                const SizedBox(width: 10),
                const Text(
                  '推荐双屏',
                  style: TextStyle(fontSize: 12, color: kUuAccent),
                ),
              ],
            ],
          ),
        );
      }),
    );

    if (picked != null && picked >= 0 && picked < items.length) {
      items[picked].onChanged?.call(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final privacyModeState = PrivacyModeState.find(id);
    return Obx(() {
      final active = privacyModeState.isNotEmpty;
      return Tooltip(
        message: active ? '点击关闭防窥黑屏' : '开启被控端防窥黑屏',
        child: InkWell(
          onTap: () => _onTap(context, privacyModeState),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            height: 28,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              color: active ? kUuAccentSoft : Colors.white.withOpacity(0.06),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? kUuAccent.withOpacity(0.7) : kUuBorder,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  active ? Icons.lock_rounded : Icons.lock_outline_rounded,
                  size: 14,
                  color: active ? kUuAccent : kUuTextMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  active ? '防窥已开' : '防窥',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? kUuTextPrimary : kUuTextMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}

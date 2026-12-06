import 'dart:async';
import 'dart:ui';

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
import 'package:flutter_hbb/models/state_model.dart';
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
    final p = UuPalette.of(context);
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
            color: p.surfaceTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.border),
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
                style: TextStyle(
                  fontSize: 12,
                  color: p.textPrimary,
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

/// Ultra-light translucent network HUD floating non-obstructively near the top-right.
class UuTransparentStatusPill extends StatelessWidget {
  final String id;
  final FFI ffi;

  const UuTransparentStatusPill({
    Key? key,
    required this.id,
    required this.ffi,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final p = UuPalette.of(context);
    final privacyState = PrivacyModeState.find(id);
    return Positioned(
      top: 10,
      right: 16,
      child: IgnorePointer(
        child: AnimatedBuilder(
          animation: Listenable.merge([ffi.qualityMonitorModel, ffi.ffiModel]),
          builder: (context, _) {
            final data = ffi.qualityMonitorModel.data;
            final delayMs = int.tryParse(data.delay ?? '');
            final isSlow = delayMs != null && delayMs > 120;
            final direct = ffi.ffiModel.direct;
            final linkLabel = direct == false ? '中继' : '直连';

            final segments = <String>[];
            if (data.delay != null && data.delay!.isNotEmpty) {
              segments.add('${data.delay}ms');
            }
            if (data.fps != null && data.fps!.isNotEmpty) {
              segments.add('${data.fps}fps');
            }
            if (data.speed != null && data.speed!.isNotEmpty) {
              segments.add(data.speed!);
            }
            segments.add(linkLabel);

            return Obx(() {
              final privacyOn = privacyState.isNotEmpty;
              final viewOnlyOn = ffi.ffiModel.viewOnly;
              return ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: p.statusPillBg,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.statusPillBorder, width: 0.8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: isSlow ? kUuWarnAmber : kUuOnlineGreen,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          segments.join(' · '),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: p.statusPillText,
                          ),
                        ),
                        if (privacyOn) ...[
                          const SizedBox(width: 7),
                          Icon(
                            Icons.lock_rounded,
                            size: 12,
                            color: p.accent,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '防窥',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.accent,
                            ),
                          ),
                        ],
                        if (viewOnlyOn) ...[
                          const SizedBox(width: 7),
                          Icon(
                            Icons.visibility_outlined,
                            size: 12,
                            color: kUuWarnAmber,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '仅看',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: p.statusPillText,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            });
          },
        ),
      ),
    );
  }
}

/// UU-style side-docked auto-hiding floating control ball and frosted drawer.
class UuFloatingControlBall extends StatefulWidget {
  final String id;
  final FFI ffi;
  final RxBool showNetworkPill;
  final RxBool showClassicToolbar;
  final VoidCallback onToggleFullscreen;

  const UuFloatingControlBall({
    Key? key,
    required this.id,
    required this.ffi,
    required this.showNetworkPill,
    required this.showClassicToolbar,
    required this.onToggleFullscreen,
  }) : super(key: key);

  @override
  State<UuFloatingControlBall> createState() => _UuFloatingControlBallState();
}

class _UuFloatingControlBallState extends State<UuFloatingControlBall> {
  bool _dockRight = true;
  double _yFraction = 0.28;
  bool _expanded = false;
  bool _hovered = false;
  bool _tucked = true;
  bool _dragging = false;
  Offset _dragPos = Offset.zero;
  Timer? _autoHideTimer;

  UuQualityTier _qualityTier = UuQualityTier.uhd;
  int _fps = 60;
  String _viewStyle = kRemoteViewStyleAdaptive;
  bool _muted = false;
  bool _fileCopyPaste = false;
  bool _clipboardDisabled = false;

  @override
  void initState() {
    super.initState();
    _syncSessionOptions();
    _scheduleAutoHide();
  }

  @override
  void dispose() {
    _autoHideTimer?.cancel();
    super.dispose();
  }

  void _scheduleAutoHide() {
    _autoHideTimer?.cancel();
    if (_expanded || _hovered || _dragging) return;
    _autoHideTimer = Timer(const Duration(milliseconds: 2400), () {
      if (!mounted) return;
      if (!_expanded && !_hovered && !_dragging) {
        setState(() => _tucked = true);
      }
    });
  }

  Future<void> _syncSessionOptions() async {
    final sid = widget.ffi.sessionId;
    final mode = await bind.sessionGetImageQuality(sessionId: sid) ?? '';
    final custom = await bind.sessionGetCustomImageQuality(sessionId: sid);
    final i444 = bind.sessionGetToggleOptionSync(sessionId: sid, arg: kOptionI444);
    final rawFps = await bind.sessionGetOption(sessionId: sid, arg: 'custom-fps');
    final viewStyle = await bind.sessionGetViewStyle(sessionId: sid);
    final muted =
        bind.sessionGetToggleOptionSync(sessionId: sid, arg: 'disable-audio');
    final fileCopyPaste = bind.sessionGetToggleOptionSync(
      sessionId: sid,
      arg: kOptionEnableFileCopyPaste,
    );
    final clipboardDisabled =
        bind.sessionGetToggleOptionSync(sessionId: sid, arg: 'disable-clipboard');

    UuQualityTier tier = UuQualityTier.uhd;
    if (mode == kRemoteImageQualityLow) {
      tier = UuQualityTier.smooth;
    } else if (mode == kRemoteImageQualityBalanced) {
      tier = UuQualityTier.hd;
    } else if (mode == kRemoteImageQualityCustom) {
      final val = (custom != null && custom.isNotEmpty) ? custom[0] : 120;
      if (i444 || val >= 200) {
        tier = UuQualityTier.original;
      } else if (val >= 90) {
        tier = UuQualityTier.uhd;
      } else if (val >= 50) {
        tier = UuQualityTier.hd;
      } else {
        tier = UuQualityTier.smooth;
      }
    }

    final parsedFps = int.tryParse(rawFps ?? '');
    if (!mounted) return;
    setState(() {
      _qualityTier = tier;
      if (parsedFps != null && parsedFps > 0) _fps = parsedFps;
      if (viewStyle != null && viewStyle.isNotEmpty) _viewStyle = viewStyle;
      _muted = muted;
      _fileCopyPaste = fileCopyPaste;
      _clipboardDisabled = clipboardDisabled;
    });
  }

  bool get _isFileCopyPasteSupported {
    final pi = widget.ffi.ffiModel.pi;
    final is123 = versionCmp(pi.version, '1.2.4') < 0 &&
        isWindows &&
        pi.platform == kPeerPlatformWindows;
    final is124 = versionCmp(pi.version, '1.2.4') >= 0 &&
        bind.mainHasFileClipboard() &&
        pi.platformAdditions.containsKey(kPlatformAdditionsHasFileClipboard);
    return (is123 || is124) && widget.ffi.ffiModel.permissions['file'] != false;
  }

  Future<void> _applyQualityTier(UuQualityTierMeta meta) async {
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
    if (mounted) setState(() => _qualityTier = meta.tier);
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
    if (mounted) setState(() => _fps = selectedFps);
  }

  Future<void> _applyViewStyle(String style) async {
    final sid = widget.ffi.sessionId;
    await bind.sessionSetViewStyle(sessionId: sid, value: style);
    widget.ffi.canvasModel.updateViewStyle();
    if (mounted) setState(() => _viewStyle = style);
  }

  Future<void> _toggleMute() async {
    final sid = widget.ffi.sessionId;
    await bind.sessionToggleOption(sessionId: sid, value: 'disable-audio');
    if (mounted) setState(() => _muted = !_muted);
  }

  Future<void> _toggleFileCopyPaste() async {
    final sid = widget.ffi.sessionId;
    await bind.sessionToggleOption(
      sessionId: sid,
      value: kOptionEnableFileCopyPaste,
    );
    if (mounted) setState(() => _fileCopyPaste = !_fileCopyPaste);
  }

  Future<void> _toggleViewOnly() async {
    final sid = widget.ffi.sessionId;
    await bind.sessionToggleOption(
      sessionId: sid,
      value: kOptionToggleViewOnly,
    );
    final viewOnly = await bind.sessionGetToggleOption(
      sessionId: sid,
      arg: kOptionToggleViewOnly,
    );
    widget.ffi.ffiModel.setViewOnly(
      widget.id,
      viewOnly ?? !widget.ffi.ffiModel.viewOnly,
    );
  }

  Future<void> _togglePrivacy(BuildContext context) async {
    final privacyState = PrivacyModeState.find(widget.id);
    final items = toolbarPrivacyMode(privacyState, context, widget.id, widget.ffi);
    if (items.isEmpty) {
      BotToast.showText(text: '当前被控端未启用或不支持防窥隐私模式');
      return;
    }
    if (privacyState.isNotEmpty) {
      final activeItem = items.firstWhere(
        (item) => item.value,
        orElse: () => items.first,
      );
      activeItem.onChanged?.call(false);
    } else {
      items.last.onChanged?.call(true);
    }
  }

  void _expandPanel() {
    _autoHideTimer?.cancel();
    _syncSessionOptions();
    setState(() {
      _tucked = false;
      _expanded = true;
    });
  }

  void _collapsePanel() {
    setState(() => _expanded = false);
    _scheduleAutoHide();
  }

  @override
  Widget build(BuildContext context) {
    final p = UuPalette.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        final maxH = constraints.maxHeight;
        const ballSize = 44.0;
        const tuckedWidth = 22.0;
        const panelWidth = 324.0;

        final clampedY =
            (_yFraction * (maxH - ballSize - 24)).clamp(16.0, maxH - ballSize - 16);

        return Stack(
          fit: StackFit.expand,
          children: [
            if (_expanded)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: _collapsePanel,
                  child: Container(color: Colors.black.withOpacity(0.06)),
                ),
              ),
            if (!_expanded) _buildDockedOrb(p, maxW, maxH, clampedY, ballSize, tuckedWidth),
            if (_expanded) _buildExpandedPanel(context, p, isDark, maxH, panelWidth),
          ],
        );
      },
    );
  }

  Widget _buildDockedOrb(
    UuPalette p,
    double maxW,
    double maxH,
    double clampedY,
    double ballSize,
    double tuckedWidth,
  ) {
    final double w = _hovered || _dragging ? ballSize : (_tucked ? tuckedWidth : ballSize);
    final double h = _hovered || _dragging ? ballSize : (_tucked ? 56.0 : ballSize);
    final double targetTop = _dragging
        ? _dragPos.dy.clamp(12.0, maxH - h - 12)
        : clampedY;
    final double? targetLeft = _dragging
        ? _dragPos.dx.clamp(0.0, maxW - w)
        : (_dockRight ? null : (_tucked && !_hovered ? 0.0 : 10.0));
    final double? targetRight = _dragging
        ? null
        : (_dockRight ? (_tucked && !_hovered ? 0.0 : 10.0) : null);

    final borderRadius = _dragging || _hovered || !_tucked
        ? BorderRadius.circular(22)
        : (_dockRight
            ? const BorderRadius.horizontal(left: Radius.circular(18))
            : const BorderRadius.horizontal(right: Radius.circular(18)));

    return AnimatedPositioned(
      duration: _dragging ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      top: targetTop,
      left: targetLeft,
      right: targetRight,
      width: w,
      height: h,
      child: MouseRegion(
        onEnter: (_) {
          _autoHideTimer?.cancel();
          setState(() {
            _hovered = true;
            _tucked = false;
          });
        },
        onExit: (_) {
          setState(() => _hovered = false);
          _scheduleAutoHide();
        },
        child: GestureDetector(
          onTap: _expandPanel,
          onPanStart: (details) {
            _autoHideTimer?.cancel();
            final initialX = _dockRight ? (maxW - ballSize - 10) : 10.0;
            setState(() {
              _dragging = true;
              _tucked = false;
              _dragPos = Offset(initialX, clampedY);
            });
          },
          onPanUpdate: (details) {
            setState(() {
              _dragPos += details.delta;
            });
          },
          onPanEnd: (_) {
            final centerX = _dragPos.dx + ballSize / 2;
            final nextYFrac =
                ((_dragPos.dy) / (maxH - ballSize - 24)).clamp(0.06, 0.90);
            setState(() {
              _dragging = false;
              _dockRight = centerX >= maxW / 2;
              _yFraction = nextYFrac;
            });
            _scheduleAutoHide();
          },
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: _hovered || _dragging ? 0.96 : (_tucked ? 0.62 : 0.88),
            child: ClipRRect(
              borderRadius: borderRadius,
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: p.panelBg,
                    borderRadius: borderRadius,
                    border: Border.all(
                      color: _hovered ? p.accent : p.border,
                      width: _hovered ? 1.4 : 1.0,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.14),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _tucked && !_hovered && !_dragging
                        ? Icon(
                            _dockRight
                                ? Icons.chevron_left_rounded
                                : Icons.chevron_right_rounded,
                            size: 16,
                            color: p.accent,
                          )
                        : Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: p.accentSoft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.tune_rounded,
                              size: 17,
                              color: p.accent,
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedPanel(
    BuildContext context,
    UuPalette p,
    bool isDark,
    double maxH,
    double panelWidth,
  ) {
    final topPos = (_yFraction * (maxH - 180)).clamp(14.0, maxH > 520 ? maxH - 490 : 14.0);
    final panelMaxH = (maxH - topPos - 14).clamp(240.0, 560.0);
    final pi = widget.ffi.ffiModel.pi;
    final peerLabel = pi.hostname.isNotEmpty ? pi.hostname : widget.id;

    return Positioned(
      top: topPos,
      left: _dockRight ? null : 14,
      right: _dockRight ? 14 : null,
      width: panelWidth,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: panelMaxH),
        child: UuGlassBox(
          borderRadius: 16,
          blurSigma: 20,
          color: p.panelBg,
          borderColor: p.border,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: kUuOnlineGreen,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        peerLabel,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    _miniIconBtn(
                      p: p,
                      tooltip: isDark ? '切为浅色磨砂' : '切为蓝紫暗色',
                      icon: isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      onTap: () => MyTheme.changeDarkMode(
                        isDark ? ThemeMode.light : ThemeMode.dark,
                      ),
                    ),
                    Obx(() => _miniIconBtn(
                          p: p,
                          tooltip: widget.showNetworkPill.value
                              ? '隐藏右上角状态胶囊'
                              : '显示右上角状态胶囊',
                          icon: widget.showNetworkPill.value
                              ? Icons.speed_rounded
                              : Icons.visibility_off_outlined,
                          active: widget.showNetworkPill.value,
                          onTap: () => widget.showNetworkPill.toggle(),
                        )),
                    Obx(() => _miniIconBtn(
                          p: p,
                          tooltip: widget.showClassicToolbar.value
                              ? '收起经典顶部栏'
                              : '显示经典顶部栏',
                          icon: Icons.dock_rounded,
                          active: widget.showClassicToolbar.value,
                          onTap: () => widget.showClassicToolbar.toggle(),
                        )),
                    _miniIconBtn(
                      p: p,
                      tooltip: '收起面板',
                      icon: Icons.close_fullscreen_rounded,
                      onTap: _collapsePanel,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 10),

                // Section 1: Display, Multi-monitor & Virtual Display
                _sectionTitle(p, '屏幕与虚拟屏'),
                const SizedBox(height: 6),
                AnimatedBuilder(
                  animation: widget.ffi.ffiModel,
                  builder: (context, _) {
                    return Obx(() {
                      final curDisp = CurrentDisplayState.find(widget.id).value;
                      final displayCount = pi.displays.length;
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (displayCount > 0)
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (var i = 0; i < displayCount; i++)
                                  _choiceChip(
                                    p: p,
                                    label: '屏 ${i + 1}',
                                    selected: curDisp == i,
                                    onTap: () => openMonitorInTheSameTab(
                                      i,
                                      widget.ffi,
                                      pi,
                                    ),
                                  ),
                                if (displayCount > 1)
                                  _choiceChip(
                                    p: p,
                                    label: '全部屏幕',
                                    selected: curDisp == kAllDisplayValue,
                                    onTap: () => openMonitorInTheSameTab(
                                      kAllDisplayValue,
                                      widget.ffi,
                                      pi,
                                    ),
                                  ),
                              ],
                            ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              _choiceChip(
                                p: p,
                                label: '自适应 Fit',
                                selected:
                                    _viewStyle == kRemoteViewStyleAdaptive,
                                onTap: () =>
                                    _applyViewStyle(kRemoteViewStyleAdaptive),
                              ),
                              _choiceChip(
                                p: p,
                                label: '1:1 原尺寸',
                                selected:
                                    _viewStyle == kRemoteViewStyleOriginal,
                                onTap: () =>
                                    _applyViewStyle(kRemoteViewStyleOriginal),
                              ),
                              Obx(() => _choiceChip(
                                    p: p,
                                    label: stateGlobal.fullscreen.isTrue
                                        ? '退出全屏'
                                        : '全屏',
                                    selected: stateGlobal.fullscreen.isTrue,
                                    onTap: () {
                                      _collapsePanel();
                                      widget.onToggleFullscreen();
                                    },
                                  )),
                            ],
                          ),
                          if (showVirtualDisplayMenu(widget.ffi)) ...[
                            const SizedBox(height: 6),
                            _buildVirtualDisplayRow(p, pi),
                          ] else ...[
                            const SizedBox(height: 4),
                            Text(
                              '虚拟屏：被控端启用 IDD 驱动后可一键扩展虚拟显示器',
                              style:
                                  TextStyle(fontSize: 11, color: p.textMuted),
                            ),
                          ],
                        ],
                      );
                    });
                  },
                ),

                const SizedBox(height: 12),
                _sectionTitle(p, '画质与帧率'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kUuQualityTiers
                      .map((meta) => _choiceChip(
                            p: p,
                            label: meta.label,
                            selected: _qualityTier == meta.tier,
                            onTap: () => _applyQualityTier(meta),
                          ))
                      .toList(),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: kUuFpsTiers
                      .map((fps) => _choiceChip(
                            p: p,
                            label: '$fps fps',
                            selected: _fps == fps,
                            onTap: () => _applyFps(fps),
                          ))
                      .toList(),
                ),

                const SizedBox(height: 12),
                _sectionTitle(p, '隐私 · 键鼠 · Ctrl+C/V 文件互传'),
                const SizedBox(height: 6),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 6,
                  crossAxisSpacing: 6,
                  childAspectRatio: 3.15,
                  children: [
                    Obx(() {
                      final active =
                          PrivacyModeState.find(widget.id).isNotEmpty;
                      return _toggleTile(
                        p: p,
                        icon: active
                            ? Icons.lock_rounded
                            : Icons.lock_outline_rounded,
                        label: active ? '防窥已开' : '防窥黑屏',
                        active: active,
                        onTap: () => _togglePrivacy(context),
                      );
                    }),
                    AnimatedBuilder(
                      animation: widget.ffi.ffiModel,
                      builder: (context, _) {
                        final active = widget.ffi.ffiModel.viewOnly;
                        return _toggleTile(
                          p: p,
                          icon: active
                              ? Icons.visibility_rounded
                              : Icons.pan_tool_alt_outlined,
                          label: active ? '仅看已开' : '仅看模式',
                          active: active,
                          onTap: _toggleViewOnly,
                        );
                      },
                    ),
                    _toggleTile(
                      p: p,
                      icon: _muted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_outlined,
                      label: _muted ? '已静音' : '被控静音',
                      active: _muted,
                      onTap: _toggleMute,
                    ),
                    _toggleTile(
                      p: p,
                      icon: Icons.content_copy_rounded,
                      label: _fileCopyPaste
                          ? 'Ctrl+C/V已开'
                          : (_isFileCopyPasteSupported
                              ? 'Ctrl+C/V文件'
                              : '剪贴板传文件'),
                      active: _fileCopyPaste,
                      onTap: _isFileCopyPasteSupported
                          ? _toggleFileCopyPaste
                          : () => BotToast.showText(
                              text: '当前被控端不支持剪贴板文件复制粘贴'),
                    ),
                    Obx(() {
                      final blocked = BlockInputState.find(widget.id).value;
                      return _toggleTile(
                        p: p,
                        icon: blocked
                            ? Icons.keyboard_hide_rounded
                            : Icons.keyboard_outlined,
                        label: blocked ? '已禁输入' : '禁远端输入',
                        active: blocked,
                        onTap: () {
                          final rx = BlockInputState.find(widget.id);
                          bind.sessionToggleOption(
                            sessionId: widget.ffi.sessionId,
                            value: '${rx.value ? 'un' : ''}block-input',
                          );
                          rx.value = !rx.value;
                        },
                      );
                    }),
                    AnimatedBuilder(
                      animation: widget.ffi.recordingModel,
                      builder: (context, _) {
                        final rec = widget.ffi.recordingModel.start;
                        return _toggleTile(
                          p: p,
                          icon: rec
                              ? Icons.stop_circle_rounded
                              : Icons.fiber_manual_record_outlined,
                          label: rec ? '停止录屏' : '会话录屏',
                          active: rec,
                          onTap: () => widget.ffi.recordingModel.toggle(),
                        );
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                _sectionTitle(p, '快捷动作与会话'),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _actionPill(
                      p: p,
                      icon: Icons.security_rounded,
                      label: 'Ctrl+Alt+Del',
                      onTap: () => bind.sessionCtrlAltDel(
                        sessionId: widget.ffi.sessionId,
                      ),
                    ),
                    _actionPill(
                      p: p,
                      icon: Icons.screen_lock_landscape_outlined,
                      label: '远端锁屏',
                      onTap: () => bind.sessionLockScreen(
                        sessionId: widget.ffi.sessionId,
                      ),
                    ),
                    _actionPill(
                      p: p,
                      icon: Icons.folder_open_outlined,
                      label: '文件管理',
                      onTap: () {
                        _collapsePanel();
                        connect(context, widget.id, isFileTransfer: true);
                      },
                    ),
                    _actionPill(
                      p: p,
                      icon: Icons.tune_rounded,
                      label: '高级码率',
                      onTap: () async {
                        _collapsePanel();
                        await bind.sessionSetImageQuality(
                          sessionId: widget.ffi.sessionId,
                          value: kRemoteImageQualityCustom,
                        );
                        customImageQualityDialog(
                          widget.ffi.sessionId,
                          widget.id,
                          widget.ffi,
                        );
                      },
                    ),
                    _actionPill(
                      p: p,
                      icon: Icons.sync_disabled_rounded,
                      label: _clipboardDisabled ? '启用剪贴板' : '禁用剪贴板',
                      onTap: () async {
                        await bind.sessionToggleOption(
                          sessionId: widget.ffi.sessionId,
                          value: 'disable-clipboard',
                        );
                        if (mounted) {
                          setState(
                            () => _clipboardDisabled = !_clipboardDisabled,
                          );
                        }
                      },
                    ),
                  ],
                ),

                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      if (await showConnEndAuditDialogCloseCanceled(
                        ffi: widget.ffi,
                      )) {
                        return;
                      }
                      closeConnection(id: widget.id);
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444),
                      side: BorderSide(
                        color: const Color(0xFFEF4444).withOpacity(0.45),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.call_end_rounded, size: 15),
                    label: const Text(
                      '断开当前远程连接',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVirtualDisplayRow(UuPalette p, PeerInfo pi) {
    final privacyActive = PrivacyModeState.find(widget.id).isNotEmpty;
    if (pi.isRustDeskIdd) {
      final vList = pi.RustDeskVirtualDisplays;
      return Obx(() => Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < kMaxVirtualDisplayCount; i++)
                _choiceChip(
                  p: p,
                  label: '虚拟屏 ${i + 1}',
                  selected: vList.contains(i + 1),
                  onTap: privacyActive
                      ? () {}
                      : () => bind.sessionToggleVirtualDisplay(
                            sessionId: widget.ffi.sessionId,
                            index: i + 1,
                            on: !vList.contains(i + 1),
                          ),
                ),
              if (vList.isNotEmpty)
                _choiceChip(
                  p: p,
                  label: '拔出全部',
                  selected: false,
                  onTap: privacyActive
                      ? () {}
                      : () => bind.sessionToggleVirtualDisplay(
                            sessionId: widget.ffi.sessionId,
                            index: kAllVirtualDisplay,
                            on: false,
                          ),
                ),
            ],
          ));
    }
    if (pi.isAmyuniIdd) {
      final count = pi.amyuniVirtualDisplayCount;
      return Obx(() => Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                '虚拟屏: ${count.value}',
                style: TextStyle(fontSize: 11.5, color: p.textPrimary),
              ),
              _choiceChip(
                p: p,
                label: '+ 增加',
                selected: false,
                onTap: privacyActive || count.value >= 4
                    ? () {}
                    : () => bind.sessionToggleVirtualDisplay(
                          sessionId: widget.ffi.sessionId,
                          index: 0,
                          on: true,
                        ),
              ),
              _choiceChip(
                p: p,
                label: '- 减少',
                selected: false,
                onTap: privacyActive || count.value <= 0
                    ? () {}
                    : () => bind.sessionToggleVirtualDisplay(
                          sessionId: widget.ffi.sessionId,
                          index: 0,
                          on: false,
                        ),
              ),
              if (count.value > 0)
                _choiceChip(
                  p: p,
                  label: '拔出全部',
                  selected: false,
                  onTap: privacyActive
                      ? () {}
                      : () => bind.sessionToggleVirtualDisplay(
                            sessionId: widget.ffi.sessionId,
                            index: kAllVirtualDisplay,
                            on: false,
                          ),
                ),
            ],
          ));
    }
    return const SizedBox.shrink();
  }

  Widget _sectionTitle(UuPalette p, String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        color: p.textMuted,
      ),
    );
  }

  Widget _miniIconBtn({
    required UuPalette p,
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
    bool active = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          width: 26,
          height: 26,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: active ? p.accentSoft : p.surfaceTint,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(
              color: active ? p.accent.withOpacity(0.5) : p.border,
            ),
          ),
          child: Icon(
            icon,
            size: 14,
            color: active ? p.accent : p.textMuted,
          ),
        ),
      ),
    );
  }

  Widget _choiceChip({
    required UuPalette p,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5.5),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.surfaceTint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? p.accent : p.border,
            width: selected ? 1.2 : 0.9,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? p.accent : p.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _toggleTile({
    required UuPalette p,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: active ? p.accentSoft : p.surfaceTint,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: active ? p.accent : p.border,
            width: active ? 1.2 : 0.9,
          ),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: active ? p.accent : p.textMuted,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? p.accent : p.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _actionPill({
    required UuPalette p,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: p.surfaceTint,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: p.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: p.textPrimary),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(fontSize: 11.5, color: p.textPrimary),
            ),
          ],
        ),
      ),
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
    final p = UuPalette.of(context);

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
                      color: selected ? p.accent : p.textPrimary,
                    ),
                  ),
                  Text(
                    meta.desc,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
              if (selected)
                Icon(Icons.check_rounded, size: 16, color: p.accent),
            ],
          ),
        );
      }),
      PopupMenuItem<String>(
        enabled: false,
        height: 8,
        padding: EdgeInsets.zero,
        child: Divider(height: 1, color: p.border),
      ),
      PopupMenuItem<String>(
        value: 'custom_dialog',
        height: 36,
        child: Row(
          children: [
            Icon(Icons.tune_rounded, size: 15, color: p.textMuted),
            const SizedBox(width: 8),
            Text(
              '自定义码率 / 高级…',
              style: TextStyle(fontSize: 12, color: p.textPrimary),
            ),
          ],
        ),
      ),
    ];

    final picked = await showMenu<String>(
      context: context,
      position: position,
      color: p.popoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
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
    final p = UuPalette.of(context);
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
            color: p.surfaceTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '画质: ',
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
              Text(
                _currentLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_drop_down, size: 16, color: p.textMuted),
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
    final p = UuPalette.of(context);

    final picked = await showMenu<int>(
      context: context,
      position: position,
      color: p.popoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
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
                  color: selected ? p.accent : p.textPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Text(
                uuFpsTierDesc(fps),
                style: TextStyle(fontSize: 12, color: p.textMuted),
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
    final p = UuPalette.of(context);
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
            color: p.surfaceTint,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: p.border),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '帧率: ',
                style: TextStyle(fontSize: 12, color: p.textMuted),
              ),
              Text(
                '$_fps',
                style: TextStyle(
                  fontSize: 12,
                  color: p.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_drop_down, size: 16, color: p.textMuted),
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
    final p = UuPalette.of(context);

    final picked = await showMenu<int>(
      context: context,
      position: position,
      color: p.popoverBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: p.border),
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
                style: TextStyle(fontSize: 12, color: p.textPrimary),
                child: items[i].child,
              ),
              if (isRecommendedMode2) ...[
                const SizedBox(width: 10),
                Text(
                  '推荐双屏',
                  style: TextStyle(fontSize: 12, color: p.accent),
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
    final p = UuPalette.of(context);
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
              color: active ? p.accentSoft : p.surfaceTint,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: active ? p.accent.withOpacity(0.75) : p.border,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  active ? Icons.lock_rounded : Icons.lock_outline_rounded,
                  size: 14,
                  color: active ? p.accent : p.textMuted,
                ),
                const SizedBox(width: 4),
                Text(
                  active ? '防窥已开' : '防窥',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? p.textPrimary : p.textMuted,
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

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/common/formatter/id_formatter.dart';
import 'package:flutter_hbb/common/widgets/peer_tab_page.dart';
import 'package:flutter_hbb/common/widgets/peers_view.dart';
import 'package:flutter_hbb/desktop/pages/connection_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/desktop/widgets/uu_style.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';

enum _UuSidebarPage {
  deviceDetail,
  allDevices,
  assist,
  favorites,
}

class UuHomeShell extends StatefulWidget {
  const UuHomeShell({Key? key}) : super(key: key);

  @override
  State<UuHomeShell> createState() => _UuHomeShellState();
}

class _UuHomeShellState extends State<UuHomeShell> with WindowListener {
  final IDTextEditingController _idController = IDTextEditingController();
  final TextEditingController _idEditingController = TextEditingController();
  final TextEditingController _quickConnectController = TextEditingController();
  late final Peers _recentPeers;

  bool _registeredIdCtrl = false;
  bool _registeredTextCtrl = false;
  bool _devicesExpanded = true;
  bool _assistExpanded = true;
  bool isWindowMinimized = false;

  _UuSidebarPage _activePage = _UuSidebarPage.deviceDetail;
  String? _selectedPeerId;

  @override
  void initState() {
    super.initState();
    _recentPeers = Peers(
      name: 'uu_sidebar_recent',
      getInitPeers: null,
      loadEvent: LoadEvent.recent,
    );
    _recentPeers.addListener(_onPeersChanged);

    if (!Get.isRegistered<TextEditingController>()) {
      Get.put<TextEditingController>(_idEditingController);
      _registeredTextCtrl = true;
    }
    if (!Get.isRegistered<IDTextEditingController>()) {
      Get.put<IDTextEditingController>(_idController);
      _registeredIdCtrl = true;
    }

    windowManager.addListener(this);
    bind.mainLoadRecentPeers();

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final lastRemoteId = await bind.mainGetLastRemoteId();
      if (!mounted) return;
      if (lastRemoteId.isNotEmpty) {
        setState(() {
          _idController.id = lastRemoteId;
          _quickConnectController.text = lastRemoteId;
          _selectedPeerId ??= lastRemoteId;
        });
      }
    });
  }

  void _onPeersChanged() {
    if (!mounted) return;
    setState(() {
      if (_selectedPeerId == null && _recentPeers.peers.isNotEmpty) {
        _selectedPeerId = _recentPeers.peers.first.id;
      }
    });
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _recentPeers.removeListener(_onPeersChanged);
    _recentPeers.dispose();
    _idController.dispose();
    _idEditingController.dispose();
    _quickConnectController.dispose();
    if (_registeredIdCtrl && Get.isRegistered<IDTextEditingController>()) {
      Get.delete<IDTextEditingController>();
    }
    if (_registeredTextCtrl && Get.isRegistered<TextEditingController>()) {
      Get.delete<TextEditingController>();
    }
    super.dispose();
  }

  @override
  void onWindowEvent(String eventName) {
    super.onWindowEvent(eventName);
    if (eventName == 'minimize') {
      isWindowMinimized = true;
    } else if (eventName == 'maximize' || eventName == 'restore') {
      if (isWindowMinimized && isWindows) {
        Get.forceAppUpdate();
      }
      isWindowMinimized = false;
    }
  }

  @override
  void onWindowEnterFullScreen() {
    stateGlobal.resizeEdgeSize.value = 0;
  }

  @override
  void onWindowLeaveFullScreen() {
    stateGlobal.resizeEdgeSize.value = stateGlobal.isMaximized.isTrue
        ? kMaximizeEdgeSize
        : windowResizeEdgeSize;
  }

  @override
  void onWindowClose() {
    super.onWindowClose();
    bind.mainOnMainWindowClose();
  }

  Peer? get _selectedPeer {
    if (_recentPeers.peers.isEmpty) return null;
    if (_selectedPeerId != null) {
      for (final p in _recentPeers.peers) {
        if (p.id == _selectedPeerId) return p;
      }
    }
    return _recentPeers.peers.first;
  }

  String _peerDisplayName(Peer peer) {
    if (peer.alias.trim().isNotEmpty) return peer.alias.trim();
    if (peer.hostname.trim().isNotEmpty) return peer.hostname.trim();
    return peer.id;
  }

  IconData _platformIcon(String platform) {
    final lower = platform.toLowerCase();
    if (lower.contains('mac') || lower.contains('darwin')) {
      return Icons.laptop_mac_rounded;
    }
    if (lower.contains('android') || lower.contains('ios')) {
      return Icons.smartphone_rounded;
    }
    if (lower.contains('linux')) {
      return Icons.terminal_rounded;
    }
    return Icons.desktop_windows_rounded;
  }

  void _connectPeer(
    String rawId, {
    bool isFileTransfer = false,
    bool isViewCamera = false,
    bool isTerminal = false,
    bool isTcpTunneling = false,
  }) {
    final trimmed = rawId.trim();
    if (trimmed.isEmpty) return;
    _idController.id = trimmed;
    connect(
      context,
      trimmed,
      isFileTransfer: isFileTransfer,
      isViewCamera: isViewCamera,
      isTerminal: isTerminal,
      isTcpTunneling: isTcpTunneling,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isOutgoingOnly = bind.isOutgoingOnly();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final p = UuPalette.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          width: 216,
          decoration: BoxDecoration(
            color: p.bgSidebar,
            border: Border(right: BorderSide(color: p.border, width: 1)),
          ),
          child: _buildSidebar(context, isDark, p),
        ),
        Expanded(
          child: Container(
            color: p.bgMain,
            child: Column(
              children: [
                Expanded(child: _buildMainPane(context, isDark, p)),
                if (!isOutgoingOnly) Divider(height: 1, color: p.border),
                if (!isOutgoingOnly) const OnlineStatusWidget(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSidebar(BuildContext context, bool isDark, UuPalette p) {
    final textPrimary = p.textPrimary;
    final textMuted = p.textMuted;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            children: [
              _buildGroupHeader(
                icon: Icons.devices_rounded,
                title: '我的设备',
                expanded: _devicesExpanded,
                textColor: textPrimary,
                mutedColor: textMuted,
                onTap: () => setState(() => _devicesExpanded = !_devicesExpanded),
              ),
              if (_devicesExpanded) ...[
                const SizedBox(height: 2),
                ..._recentPeers.peers.take(8).map((peer) {
                  final selected = _activePage == _UuSidebarPage.deviceDetail &&
                      _selectedPeer?.id == peer.id;
                  return _buildSidebarRow(
                    selected: selected,
                    palette: p,
                    icon: _platformIcon(peer.platform),
                    iconColor: selected ? p.accent : textMuted,
                    label: _peerDisplayName(peer),
                    trailing: peer.online
                        ? Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: kUuOnlineGreen,
                              shape: BoxShape.circle,
                            ),
                          )
                        : null,
                    textColor: selected ? textPrimary : textMuted,
                    onTap: () {
                      setState(() {
                        _selectedPeerId = peer.id;
                        _activePage = _UuSidebarPage.deviceDetail;
                      });
                    },
                  );
                }),
                _buildSidebarRow(
                  selected: _activePage == _UuSidebarPage.allDevices,
                  palette: p,
                  icon: Icons.grid_view_rounded,
                  iconColor: p.accent,
                  label: '全部设备',
                  textColor: textPrimary,
                  onTap: () =>
                      setState(() => _activePage = _UuSidebarPage.allDevices),
                ),
              ],
              const SizedBox(height: 10),
              _buildGroupHeader(
                icon: Icons.hub_outlined,
                title: '远程协助',
                expanded: _assistExpanded,
                textColor: textPrimary,
                mutedColor: textMuted,
                onTap: () => setState(() => _assistExpanded = !_assistExpanded),
              ),
              if (_assistExpanded) ...[
                const SizedBox(height: 2),
                _buildSidebarRow(
                  selected: _activePage == _UuSidebarPage.assist,
                  palette: p,
                  icon: Icons.add_link_rounded,
                  iconColor: p.accent,
                  label: '开始协助',
                  textColor: textPrimary,
                  onTap: () =>
                      setState(() => _activePage = _UuSidebarPage.assist),
                ),
                _buildSidebarRow(
                  selected: _activePage == _UuSidebarPage.favorites,
                  palette: p,
                  icon: Icons.bookmark_rounded,
                  iconColor: p.accent,
                  label: '收藏设备',
                  textColor: textPrimary,
                  onTap: () =>
                      setState(() => _activePage = _UuSidebarPage.favorites),
                ),
              ],
            ],
          ),
        ),
        Divider(height: 1, color: p.border),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 2),
          child: _buildSidebarRow(
            selected: false,
            palette: p,
            icon: isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
            iconColor: p.accent,
            label: isDark ? '切换浅色磨砂' : '切换蓝紫暗色',
            textColor: textPrimary,
            onTap: () => MyTheme.changeDarkMode(
              isDark ? ThemeMode.light : ThemeMode.dark,
            ),
          ),
        ),
        if (!bind.isDisableSettings())
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 2, 8, 8),
            child: _buildSidebarRow(
              selected: false,
              palette: p,
              icon: Icons.settings_outlined,
              iconColor: textMuted,
              label: translate('Settings'),
              textColor: textPrimary,
              onTap: () => DesktopTabPage.onAddSetting(),
            ),
          ),
      ],
    );
  }

  Widget _buildGroupHeader({
    required IconData icon,
    required String title,
    required bool expanded,
    required Color textColor,
    required Color mutedColor,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        child: Row(
          children: [
            Icon(icon, size: 15, color: textColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
            Icon(
              expanded
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              size: 16,
              color: mutedColor,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebarRow({
    required bool selected,
    required UuPalette palette,
    required IconData icon,
    required Color iconColor,
    required String label,
    required Color textColor,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 34,
        margin: const EdgeInsets.symmetric(vertical: 1),
        decoration: BoxDecoration(
          color: selected ? palette.accentSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Container(
              width: 3,
              height: 16,
              decoration: BoxDecoration(
                color: selected ? palette.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(width: 8),
            Icon(icon, size: 15, color: iconColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  color: textColor,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              trailing,
            ],
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildMainPane(BuildContext context, bool isDark, UuPalette p) {
    switch (_activePage) {
      case _UuSidebarPage.deviceDetail:
        return _buildDeviceDetailView(context, p);
      case _UuSidebarPage.allDevices:
        return _buildUnifiedCollectionPane(
          palette: p,
          title: '全部设备',
          subtitle: '已发现、近期连接与本地记录设备，支持卡片快速连接与右键操作',
          child: PeerTabPage(),
        );
      case _UuSidebarPage.assist:
        return _buildAssistView(context, p);
      case _UuSidebarPage.favorites:
        return _buildUnifiedCollectionPane(
          palette: p,
          title: '收藏设备',
          subtitle: '固定常用办公主力主机与双屏工作站，随时一键直连',
          child: FavoritePeersView(menuPadding: kDesktopMenuPadding),
        );
    }
  }

  Widget _buildUnifiedCollectionPane({
    required UuPalette palette,
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: palette.textPrimary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: palette.textMuted),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: palette.cardBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceDetailView(BuildContext context, UuPalette p) {
    final peer = _selectedPeer;
    final title = peer != null ? _peerDisplayName(peer) : '快速直连桌面';
    final targetId = peer?.id ?? _quickConnectController.text.trim();
    final isOnline = peer?.online ?? false;
    final cardColor = p.cardBg;
    final borderColor = p.border;
    final textPrimary = p.textPrimary;
    final textMuted = p.textMuted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isOnline
                      ? kUuOnlineGreen.withOpacity(0.18)
                      : p.surfaceTint,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: isOnline
                        ? kUuOnlineGreen.withOpacity(0.55)
                        : borderColor,
                  ),
                ),
                child: Text(
                  peer == null ? '直连' : (isOnline ? '在线' : '就绪'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isOnline ? kUuOnlineGreen : textMuted,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: textPrimary,
                  ),
                ),
              ),
              const Spacer(),
              if (peer != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surfaceTint,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    peer.id,
                    style: TextStyle(fontSize: 12, color: textMuted),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: borderColor),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                InkWell(
                  onTap: () {
                    if (targetId.isNotEmpty) {
                      _connectPeer(targetId);
                    } else {
                      setState(() => _activePage = _UuSidebarPage.assist);
                    }
                  },
                  child: Container(
                    height: 200,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.15, -0.1),
                        radius: 1.05,
                        colors: p.heroGradient,
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              if (targetId.isNotEmpty) {
                                _connectPeer(targetId);
                              } else {
                                setState(
                                    () => _activePage = _UuSidebarPage.assist);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: p.accent,
                              elevation: 2,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                            icon: const Icon(Icons.play_arrow_rounded, size: 18),
                            label: Text(
                              targetId.isNotEmpty ? '进入远程桌面' : '输入 IP:端口 开始连接',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 11, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.24),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                  color: Colors.white.withOpacity(0.22)),
                            ),
                            child: const Text(
                              '支持 流畅/高清/超清/原画4:4:4 · 虚拟屏/多屏切换 · Ctrl+C/V互传 · 侧边悬浮球',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Divider(height: 1, color: borderColor),
                SizedBox(
                  height: 44,
                  child: Row(
                    children: [
                      _heroActionItem(
                        icon: Icons.folder_open_outlined,
                        label: '文件传输',
                        textColor: textPrimary,
                        onTap: () => _connectPeer(targetId, isFileTransfer: true),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      _heroActionItem(
                        icon: Icons.terminal_rounded,
                        label: '终端',
                        textColor: textPrimary,
                        onTap: () => _connectPeer(targetId, isTerminal: true),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      _heroActionItem(
                        icon: Icons.settings_ethernet_rounded,
                        label: '端口映射',
                        textColor: textPrimary,
                        onTap: () => _connectPeer(targetId, isTcpTunneling: true),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      _heroActionItem(
                        icon: Icons.videocam_outlined,
                        label: '查看画面',
                        textColor: textPrimary,
                        onTap: () => _connectPeer(targetId, isViewCamera: true),
                      ),
                      VerticalDivider(width: 1, color: borderColor),
                      _heroActionItem(
                        icon: Icons.grid_view_rounded,
                        label: '全部',
                        textColor: textPrimary,
                        onTap: () => setState(
                            () => _activePage = _UuSidebarPage.allDevices),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            '快速直连',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _quickConnectController,
                    style: TextStyle(fontSize: 13, color: textPrimary),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '输入 IP:端口 或设备 ID（如 183.159.104.150:8899）',
                      hintStyle: TextStyle(fontSize: 12, color: textMuted),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: borderColor),
                      ),
                    ),
                    onSubmitted: (v) => _connectPeer(v),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: () => _connectPeer(_quickConnectController.text),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text('连接', style: TextStyle(fontSize: 13)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroActionItem({
    required IconData icon,
    required String label,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Center(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: textColor),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: textColor),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssistView(BuildContext context, UuPalette p) {
    final cardColor = p.cardBg;
    final borderColor = p.border;
    final textPrimary = p.textPrimary;
    final textMuted = p.textMuted;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '远程协助',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      Text(
                        '本设备',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            DesktopSettingPage.switch2page(SettingsTabKey.safety),
                        child: Text(
                          '安全与固定密码设置',
                          style: TextStyle(fontSize: 12, color: p.accent),
                        ),
                      ),
                    ],
                  ),
                ),
                Divider(height: 1, color: borderColor),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: AnimatedBuilder(
                    animation: gFFI.serverModel,
                    builder: (context, _) {
                      final myId = gFFI.serverModel.serverId.text;
                      return Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '本设备 ID',
                                  style: TextStyle(
                                      fontSize: 12, color: textMuted),
                                ),
                                const SizedBox(height: 4),
                                SelectableText(
                                  myId.isEmpty ? '...' : myId,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: myId));
                              showToast(translate('Copied'));
                            },
                            icon: const Icon(Icons.copy_rounded, size: 14),
                            label: const Text('复制 ID',
                                style: TextStyle(fontSize: 12)),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: borderColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '远控伙伴设备',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '通过目标设备的【IP:端口】或【设备 ID】及固定密码启动远程控制',
                  style: TextStyle(fontSize: 12, color: textMuted),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _idController,
                        style: TextStyle(fontSize: 13, color: textPrimary),
                        decoration: InputDecoration(
                          isDense: true,
                          hintText: '请输入 IP:端口 或设备 ID',
                          hintStyle: TextStyle(fontSize: 12, color: textMuted),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: borderColor),
                          ),
                        ),
                        onSubmitted: (v) => _connectPeer(v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    ElevatedButton(
                      onPressed: () => _connectPeer(_idController.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 11),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('连接', style: TextStyle(fontSize: 13)),
                    ),
                  ],
                ),
                if (_recentPeers.peers.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  Divider(height: 1, color: borderColor),
                  const SizedBox(height: 10),
                  Text(
                    '最近连接',
                    style: TextStyle(fontSize: 12, color: textMuted),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _recentPeers.peers.take(6).map((peer) {
                      return ActionChip(
                        label: Text(
                          _peerDisplayName(peer),
                          style: TextStyle(fontSize: 12, color: textPrimary),
                        ),
                        avatar: Icon(
                          Icons.star_border_rounded,
                          size: 14,
                          color: p.accent,
                        ),
                        backgroundColor: p.surfaceTint,
                        side: BorderSide(color: borderColor),
                        onPressed: () => _connectPeer(peer.id),
                      );
                    }).toList(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

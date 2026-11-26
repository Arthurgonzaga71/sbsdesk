import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/common/widgets/dialog.dart';
import 'package:flutter_hbb/common/widgets/animated_rotation_widget.dart';
import 'package:flutter_hbb/common/widgets/custom_password.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/connection_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_tab_page.dart';
import 'package:flutter_hbb/desktop/models/sbs_session_history.dart';
import 'package:flutter_hbb/desktop/utils/sbs_window_drag_area.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_my_computer_page.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_device_card.dart';
import 'package:flutter_hbb/desktop/widgets/update_progress.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/peer_model.dart';
import 'package:flutter_hbb/models/server_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:flutter_hbb/utils/multi_window_manager.dart';
import 'package:flutter_hbb/utils/platform_channel.dart';
import 'package:get/get.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';
import 'package:window_size/window_size.dart' as window_size;
import '../widgets/button.dart';
import '../widgets/sbs_design_system.dart';

enum _SbsSection {
  overview,
  newConnection,
  myComputer,
  devices,
  sessions,
  security,
  settings,
  navigation,
}

class DesktopHomePage extends StatefulWidget {
  const DesktopHomePage({Key? key}) : super(key: key);

  @override
  State<DesktopHomePage> createState() => _DesktopHomePageState();
}

class _DesktopHomePageState extends State<DesktopHomePage>
    with AutomaticKeepAliveClientMixin, WidgetsBindingObserver {
  final _leftPaneScrollController = ScrollController();

  @override
  bool get wantKeepAlive => true;
  var systemError = '';
  StreamSubscription? _uniLinksSubscription;
  var svcStopped = false.obs;
  var watchIsCanScreenRecording = false;
  var watchIsProcessTrust = false;
  var watchIsInputMonitoring = false;
  var watchIsCanRecordAudio = false;
  Timer? _updateTimer;
  bool isCardClosed = false;
  _SbsSection _sbsSection = _SbsSection.overview;
  bool _showFavoriteDevices = false;
  bool _showDevicesGrid = false;
  bool _showCompactPassword = false;
  String _deviceSearchQuery = '';
  bool _queryingSbsPeerStatus = false;
  Timer? _sbsPeerStatusTimer;
  Timer? _sbsActivityTimer;
  bool _loadingSbsRemoteSessions = false;
  List<RemoteSessionInfo> _sbsOpenRemoteSessions = const [];
  bool _loadingSbsHistory = false;
  List<SbsSessionRecord> _sbsSessionHistory = const [];

  final RxBool _editHover = false.obs;
  final RxBool _block = false.obs;

  final GlobalKey _childKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isIncomingOnly = bind.isIncomingOnly();
    if (isIncomingOnly) {
      return _buildBlock(child: buildLeftPane(context));
    }
    if (bind.mainGetAppNameSync() == 'SBS Desk') {
      return _buildBlock(
        child: ChangeNotifierProvider.value(
          value: gFFI.serverModel,
          child: _sbsSection == _SbsSection.overview
              ? _buildSbsCompactHome(context)
              : _buildSbsCompactSection(context),
        ),
      );
    }
    return _buildBlock(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          buildLeftPane(context),
          const VerticalDivider(width: 1),
          Expanded(child: buildRightPane(context)),
        ],
      ),
    );
  }

  Widget _buildSbsSidebar(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 920;
    Widget navItem(_SbsSection section, String label, IconData icon) =>
        _buildSbsNavItem(context, section, label, icon, compact: compact);

    return Container(
      width: compact ? 72 : 218,
      color: SbsPalette.surface,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        navItem(
            _SbsSection.overview, 'Visão geral', Icons.space_dashboard_rounded),
        navItem(
            _SbsSection.newConnection, 'Nova conexão', Icons.add_link_rounded),
        navItem(_SbsSection.myComputer, 'Meu computador',
            Icons.desktop_windows_rounded),
        navItem(_SbsSection.devices, 'Dispositivos', Icons.devices_rounded),
        navItem(_SbsSection.sessions, 'Atividade', Icons.history_rounded),
        if (DesktopSettingPage.tabKeys.contains(SettingsTabKey.safety))
          navItem(_SbsSection.security, 'Segurança', Icons.shield_outlined),
        navItem(_SbsSection.settings, 'Configurações', Icons.tune_rounded),
        const Spacer(),
        const Divider(height: 1),
        Padding(
          padding: EdgeInsets.fromLTRB(
              compact ? 0 : 18, 12, compact ? 0 : 18, compact ? 12 : 16),
          child: compact
              ? const Tooltip(
                  message: 'SBS Desk',
                  child: Icon(Icons.info_outline_rounded,
                      size: 18, color: SbsPalette.secondaryText),
                )
              : const Text('SBS DESK',
                  style: TextStyle(
                      color: SbsPalette.secondaryText,
                      fontSize: 10,
                      fontWeight: FontWeight.w600)),
        ),
      ]),
    );
  }

  Widget _buildSbsSidebarLegacy(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 340,
      decoration: BoxDecoration(
        color: colors.surface,
        border:
            Border(right: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 20, 20),
            child: Row(
              children: [
                const SbsBrandLogo(width: 48, height: 38),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SBS DESK',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                    ),
                    Text(
                      'ACESSO REMOTO',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 9,
                            letterSpacing: 1.3,
                            fontWeight: FontWeight.w700,
                            color: colors.secondary,
                          ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 22, 12, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'ESTE COMPUTADOR',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: colors.secondary,
                          ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      translate('desk_tip'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 12),
                  buildIDBoard(context),
                  buildPasswordBoard(context),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
            child: OutlinedButton.icon(
              onPressed: _openSbsSettings,
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: Text(translate('Settings')),
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                foregroundColor: Theme.of(context).textTheme.bodyMedium?.color,
                side: BorderSide(color: Theme.of(context).dividerColor),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSbsCompactHome(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: SizedBox(
            height: 52,
            child: Row(children: [
              Expanded(
                child: SbsWindowDragArea(
                  child: SizedBox.expand(
                    child: Row(children: [
                      const SbsBrandLogo(width: 42, height: 34),
                      const SizedBox(width: 9),
                      const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('SBS DESK',
                              style: TextStyle(
                                  color: SbsPalette.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8)),
                          Text('Acesso remoto seguro',
                              style: TextStyle(
                                  color: SbsPalette.secondaryText,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ]),
                  ),
                ),
              ),
              SbsWindowDragArea(
                tooltip: null,
                cursor: SystemMouseCursors.grab,
                child: SizedBox(
                  width: 72,
                  height: 52,
                  child: Center(
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: SbsPalette.card,
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(color: SbsPalette.outline),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.drag_indicator_rounded,
                              size: 17, color: SbsPalette.accent),
                          SizedBox(width: 4),
                          Text(
                            'Mover',
                            style: TextStyle(
                              color: SbsPalette.secondaryText,
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Configurações',
                visualDensity: VisualDensity.compact,
                onPressed: () => _selectSbsSection(_SbsSection.navigation),
                icon: const Icon(Icons.menu_rounded, size: 19),
              ),
            ]),
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Obx(() {
                    final status = svcStopped.value
                        ? SvcStatus.notReady
                        : stateGlobal.svcStatus.value;
                    return SbsStatusPill(
                      label: status == SvcStatus.ready
                          ? 'Servidor de ID conectado'
                          : status == SvcStatus.connecting
                              ? 'Conectando ao servidor de ID'
                              : svcStopped.value
                                  ? 'Serviço parado'
                                  : 'Servidor de ID indisponível',
                      color: status == SvcStatus.ready
                          ? SbsPalette.success
                          : status == SvcStatus.connecting
                              ? SbsPalette.warning
                              : SbsPalette.error,
                    );
                  }),
                ),
                const SizedBox(height: 8),
                if (isWindows &&
                    !bind.mainIsInstalled() &&
                    !bind.isDisableInstallation())
                  SbsCard(
                    padding: const EdgeInsets.all(10),
                    child: Row(children: [
                      const Icon(Icons.info_outline_rounded,
                          color: SbsPalette.warning, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(translate('install_tip'),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: SbsPalette.secondaryText, fontSize: 10)),
                      ),
                      TextButton(
                        onPressed: () => bind.mainGotoInstall(),
                        child: const Text('Instalar'),
                      ),
                    ]),
                  ),
                _buildCompactIdentityCard(context),
                const SizedBox(height: 8),
                ConnectionPage(sbsCompact: true),
                const SizedBox(height: 8),
                Row(children: [
                  const Expanded(
                    child: Text('Dispositivos recentes',
                        style: TextStyle(
                            color: SbsPalette.text,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      _sbsSection = _SbsSection.devices;
                      unawaited(_querySbsPeerOnlines());
                    }),
                    child: const Text('Ver todos'),
                  ),
                ]),
                SizedBox(
                  height: 145,
                  child: SbsCard(
                    padding: const EdgeInsets.fromLTRB(6, 4, 6, 4),
                    child: _buildSbsPeerList(context, gFFI.recentPeersModel,
                        compact: true),
                  ),
                ),
              ],
            ),
          ),
        ),
        _buildSbsFooterNavigation(),
      ],
    );
  }

  Widget _buildSbsFooterNavigation() {
    const primarySections = [
      _SbsSection.overview,
      _SbsSection.newConnection,
      _SbsSection.devices,
    ];
    final menuSelected = !primarySections.contains(_sbsSection);
    return Container(
      decoration: BoxDecoration(
        color: SbsPalette.background,
        border: Border(top: BorderSide(color: SbsPalette.outline, width: .7)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(children: [
            for (final section in primarySections)
              Expanded(
                child: _buildSbsFooterItem(
                  label: _sbsSectionLabel(section),
                  icon: _sbsSectionIcon(section),
                  selected: _sbsSection == section,
                  onTap: () => _selectSbsSection(section),
                ),
              ),
            Expanded(
              child: _buildSbsFooterItem(
                label: 'Mais',
                icon: Icons.grid_view_rounded,
                selected: menuSelected,
                onTap: () => _selectSbsSection(_SbsSection.navigation),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _buildSbsFooterItem({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) =>
      Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 5),
            decoration: BoxDecoration(
              color: selected ? SbsPalette.card : Colors.transparent,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 18, color: SbsPalette.text),
                const SizedBox(height: 3),
                Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: SbsPalette.text,
                      fontSize: 9,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    )),
              ],
            ),
          ),
        ),
      );

  String _sbsSectionLabel(_SbsSection section) => switch (section) {
        _SbsSection.overview => 'Início',
        _SbsSection.newConnection => 'Conectar',
        _SbsSection.myComputer => 'Meu computador',
        _SbsSection.devices => 'Dispositivos',
        _SbsSection.sessions => 'Atividade',
        _SbsSection.security => 'Segurança',
        _SbsSection.settings => 'Configurações',
        _SbsSection.navigation => 'Mais opções',
      };

  IconData _sbsSectionIcon(_SbsSection section) => switch (section) {
        _SbsSection.overview => Icons.home_rounded,
        _SbsSection.newConnection => Icons.add_link_rounded,
        _SbsSection.myComputer => Icons.desktop_windows_rounded,
        _SbsSection.devices => Icons.devices_rounded,
        _SbsSection.sessions => Icons.history_rounded,
        _SbsSection.security => Icons.shield_outlined,
        _SbsSection.settings => Icons.tune_rounded,
        _SbsSection.navigation => Icons.grid_view_rounded,
      };

  void _selectSbsSection(_SbsSection section) {
    if (!mounted) return;
    setState(() => _sbsSection = section);
    if (section == _SbsSection.devices) {
      unawaited(_querySbsPeerOnlines());
    }
  }

  Widget _buildSbsNavigationPage() => ListView(
        padding: EdgeInsets.zero,
        children: [
          const Text('Acesse as áreas do SBS Desk',
              style: TextStyle(color: SbsPalette.secondaryText, fontSize: 12)),
          const SizedBox(height: 10),
          for (final section in _SbsSection.values
              .where((item) => item != _SbsSection.navigation))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SbsCard(
                padding: EdgeInsets.zero,
                child: ListTile(
                  dense: true,
                  leading: Icon(_sbsSectionIcon(section),
                      color: SbsPalette.text, size: 19),
                  title: Text(_sbsSectionLabel(section),
                      style: const TextStyle(
                          color: SbsPalette.text,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right_rounded,
                      color: SbsPalette.secondaryText),
                  onTap: () => _selectSbsSection(section),
                ),
              ),
            ),
        ],
      );

  Widget _buildCompactIdentityCard(BuildContext context) {
    final model = gFFI.serverModel;
    return SbsCard(
      padding: const EdgeInsets.fromLTRB(12, 9, 8, 7),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('MEU COMPUTADOR',
            style: TextStyle(
                color: SbsPalette.accent,
                fontSize: 9,
                letterSpacing: 1,
                fontWeight: FontWeight.w700)),
        Row(children: [
          Expanded(
            child: TextFormField(
              controller: model.serverId,
              readOnly: true,
              decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  isDense: true,
                  contentPadding: EdgeInsets.zero),
              style: const TextStyle(
                  color: SbsPalette.text,
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1),
            ).workaroundFreezeLinuxMint(),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: model.serverId,
            builder: (context, value, _) => IconButton(
              tooltip: 'Copiar ID',
              visualDensity: VisualDensity.compact,
              onPressed: value.text.isEmpty
                  ? null
                  : () async {
                      await Clipboard.setData(ClipboardData(text: value.text));
                    },
              icon: const Icon(Icons.copy_rounded, size: 16),
            ),
          ),
        ]),
        Consumer<ServerModel>(
          builder: (context, current, _) {
            final hasTemporaryPassword = current.approveMode != 'click' &&
                current.verificationMethod != kUsePermanentPassword;
            final passwordLabel = current.approveMode == 'click'
                ? 'Aprovação local'
                : current.verificationMethod == kUsePermanentPassword
                    ? 'Senha permanente ativa'
                    : 'Senha temporária';
            return Row(children: [
              const Icon(Icons.key_rounded,
                  size: 13, color: SbsPalette.secondaryText),
              const SizedBox(width: 5),
              Flexible(
                child: Text(passwordLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: SbsPalette.secondaryText, fontSize: 10)),
              ),
              if (hasTemporaryPassword) ...[
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    _showCompactPassword ? current.serverPasswd.text : '••••••',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: SbsPalette.text,
                        fontSize: 11,
                        fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  tooltip:
                      _showCompactPassword ? 'Ocultar senha' : 'Mostrar senha',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(
                      () => _showCompactPassword = !_showCompactPassword),
                  icon: Icon(
                      _showCompactPassword
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 16),
                ),
                IconButton(
                  tooltip: translate('Refresh Password'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => bind.mainUpdateTemporaryPassword(),
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                ),
              ],
            ]);
          },
        ),
      ]),
    );
  }

  Future<void> _openSbsSettings() async {
    if (!mounted) return;
    setState(() => _sbsSection = _SbsSection.settings);
  }

  Widget _buildSbsCompactSection(BuildContext context) {
    final title = switch (_sbsSection) {
      _SbsSection.newConnection => 'Nova conexão',
      _SbsSection.myComputer => 'Meu computador',
      _SbsSection.devices => 'Dispositivos',
      _SbsSection.sessions => 'Atividade',
      _SbsSection.security => 'Segurança',
      _SbsSection.settings => 'Configurações',
      _SbsSection.overview => 'Visão geral',
      _SbsSection.navigation => 'Mais opções',
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 48,
          child: Row(children: [
            IconButton(
              tooltip: 'Voltar ao início',
              visualDensity: VisualDensity.compact,
              onPressed: () =>
                  setState(() => _sbsSection = _SbsSection.overview),
              icon: const Icon(Icons.arrow_back_rounded, size: 19),
            ),
            Expanded(
              child: Text(title,
                  style: const TextStyle(
                      color: SbsPalette.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
            ),
            IconButton(
              tooltip: 'Configurações',
              visualDensity: VisualDensity.compact,
              onPressed: _openSbsSettings,
              icon: const Icon(Icons.tune_rounded, size: 17),
            ),
          ]),
        ),
        const Divider(height: 1),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: _buildSbsSectionContent(context),
          ),
        ),
        _buildSbsFooterNavigation(),
      ],
    );
  }

  Widget _buildSbsNavItem(
      BuildContext context, _SbsSection section, String label, IconData icon,
      {bool compact = false}) {
    final selected = _sbsSection == section;
    final item = Padding(
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 3),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: () {
          setState(() => _sbsSection = section);
          if (section == _SbsSection.devices) {
            unawaited(_querySbsPeerOnlines());
          }
        },
        child: Container(
          height: 46,
          padding:
              EdgeInsets.symmetric(horizontal: compact ? 0 : 11, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? SbsPalette.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(9),
          ),
          child: Row(
            mainAxisAlignment:
                compact ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(icon,
                  size: 18,
                  color:
                      selected ? SbsPalette.accent : SbsPalette.secondaryText),
              if (!compact) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: selected
                              ? SbsPalette.text
                              : SbsPalette.secondaryText,
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return compact ? Tooltip(message: label, child: item) : item;
  }

  Widget _buildSbsSectionContent(BuildContext context) {
    switch (_sbsSection) {
      case _SbsSection.overview:
        return _buildSbsDashboard(context);
      case _SbsSection.navigation:
        return _buildSbsNavigationPage();
      case _SbsSection.newConnection:
        return LayoutBuilder(builder: (context, constraints) {
          final width =
              constraints.maxWidth < 480 ? constraints.maxWidth : 480.0;
          return SingleChildScrollView(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: width,
                child: ConnectionPage(sbsCompact: true),
              ),
            ),
          );
        });
      case _SbsSection.myComputer:
        return SbsMyComputerPage(
          serviceStatus: OnlineStatusWidget(),
          onRefreshPassword: bind.mainUpdateTemporaryPassword,
          generatingPasswordLabel: translate('Generating ...'),
          onOpenSecurity: () => setState(() {
            _sbsSection = _SbsSection.security;
          }),
        );
      case _SbsSection.devices:
        return LayoutBuilder(builder: (context, constraints) {
          final canShowGrid = constraints.maxWidth >= 620;
          final useGrid = _showDevicesGrid && canShowGrid;
          final peers = _showFavoriteDevices
              ? gFFI.favoritePeersModel
              : gFFI.recentPeersModel;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                _deviceFilterButton('Recentes', !_showFavoriteDevices, () {
                  setState(() => _showFavoriteDevices = false);
                  unawaited(_querySbsPeerOnlines());
                }),
                const SizedBox(width: 8),
                _deviceFilterButton('Favoritos', _showFavoriteDevices, () {
                  setState(() => _showFavoriteDevices = true);
                  unawaited(_querySbsPeerOnlines());
                }),
                if (canShowGrid) ...[
                  const Spacer(),
                  _deviceViewModeButton(
                    icon: Icons.view_list_rounded,
                    tooltip: 'Visualizar em lista',
                    selected: !_showDevicesGrid,
                    onPressed: () => setState(() => _showDevicesGrid = false),
                  ),
                  _deviceViewModeButton(
                    icon: Icons.grid_view_rounded,
                    tooltip: 'Visualizar em cartões',
                    selected: _showDevicesGrid,
                    onPressed: () => setState(() => _showDevicesGrid = true),
                  ),
                ],
              ]),
              const SizedBox(height: 10),
              SizedBox(
                height: 42,
                child: TextField(
                  onChanged: (value) =>
                      setState(() => _deviceSearchQuery = value.trim()),
                  style: const TextStyle(color: SbsPalette.text, fontSize: 12),
                  decoration: InputDecoration(
                    hintText: 'Buscar por nome, ID ou plataforma',
                    hintStyle: const TextStyle(
                        color: SbsPalette.secondaryText, fontSize: 12),
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    filled: true,
                    fillColor: SbsPalette.surface,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: SbsPalette.outline),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: SbsPalette.outline),
                    ),
                  ),
                ).workaroundFreezeLinuxMint(),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: useGrid
                    ? _buildSbsPeerGrid(context, peers,
                        query: _deviceSearchQuery)
                    : _buildSbsPeerList(context, peers,
                        query: _deviceSearchQuery),
              ),
            ],
          );
        });
      case _SbsSection.sessions:
        return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SbsCard(
                child: Obx(() => Row(children: [
                      const Icon(Icons.sensors_rounded,
                          color: SbsPalette.accent, size: 20),
                      const SizedBox(width: 10),
                      Text(
                          'Sessões remotas ativas: ${stateGlobal.videoConnCount.value}',
                          style: const TextStyle(color: SbsPalette.text)),
                    ])),
              ),
              const SizedBox(height: 12),
              Expanded(
                  child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: [
                    const Expanded(
                      child: Text('Janelas remotas abertas',
                          style: TextStyle(
                              color: SbsPalette.secondaryText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      tooltip: 'Atualizar sessões abertas',
                      visualDensity: VisualDensity.compact,
                      onPressed: () => unawaited(_loadSbsOpenRemoteSessions()),
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                    ),
                  ]),
                  const SizedBox(height: 6),
                  SizedBox(height: 164, child: _buildSbsOpenRemoteWindows()),
                  const SizedBox(height: 12),
                  Row(children: [
                    const Expanded(
                      child: Text('Histórico local de conexões',
                          style: TextStyle(
                              color: SbsPalette.secondaryText,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ),
                    IconButton(
                      tooltip: 'Apagar histórico local',
                      visualDensity: VisualDensity.compact,
                      onPressed: _sbsSessionHistory.isEmpty
                          ? null
                          : () => _confirmClearSbsSessionHistory(context),
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Expanded(child: _buildSbsSessionHistory()),
                ],
              )),
            ]);
      case _SbsSection.security:
        return DesktopSettingPage(
            key: const ValueKey('sbs-security-settings'),
            initialTabkey: SettingsTabKey.safety,
            showNavigation: false);
      case _SbsSection.settings:
        return DesktopSettingPage(
            key: const ValueKey('sbs-general-settings'),
            initialTabkey: SettingsTabKey.general,
            showHeader: false);
    }
  }

  Widget _buildSbsOpenRemoteWindows() {
    if (_sbsOpenRemoteSessions.isEmpty) {
      return SbsCard(
        padding: const EdgeInsets.all(12),
        child: Center(
          child: Text(
            _loadingSbsRemoteSessions
                ? 'Consultando janelas remotas…'
                : 'Nenhuma janela remota aberta.',
            textAlign: TextAlign.center,
            style:
                const TextStyle(color: SbsPalette.secondaryText, fontSize: 12),
          ),
        ),
      );
    }
    return ListView.separated(
      itemCount: _sbsOpenRemoteSessions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 6),
      itemBuilder: (context, index) {
        final session = _sbsOpenRemoteSessions[index];
        final peerId = session.peerId;
        final alias = bind.mainGetPeerOptionSync(id: peerId, key: 'alias');
        final name = alias.isNotEmpty ? alias : peerId;
        return SbsCard(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(children: [
            const Icon(Icons.desktop_windows_rounded,
                color: SbsPalette.success, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: SbsPalette.text,
                            fontWeight: FontWeight.w600,
                            fontSize: 12)),
                    Text(peerId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: SbsPalette.secondaryText, fontSize: 10)),
                  ]),
            ),
            TextButton(
              onPressed: () => _focusSbsRemoteSession(context, session),
              child: const Text('Abrir'),
            ),
          ]),
        );
      },
    );
  }

  Future<void> _focusSbsRemoteSession(
      BuildContext context, RemoteSessionInfo session) async {
    final focused = await rustDeskWinManager.activateRemoteSession(session);
    if (!focused && mounted) {
      await connect(context, session.peerId);
    }
  }

  Widget _buildSbsSessionHistory() {
    if (_sbsSessionHistory.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.history_rounded,
                size: 34, color: SbsPalette.secondaryText),
            const SizedBox(height: 10),
            Text(
              _loadingSbsHistory
                  ? 'Carregando histórico…'
                  : 'As conexões concluídas aparecerão aqui após receberem a primeira imagem.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: SbsPalette.secondaryText),
            ),
          ]),
        ),
      );
    }
    return ListView.separated(
      itemCount: _sbsSessionHistory.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final record = _sbsSessionHistory[index];
        final localStart = record.startedAt.toLocal();
        final date = '${localStart.day.toString().padLeft(2, '0')}/'
            '${localStart.month.toString().padLeft(2, '0')}/${localStart.year}';
        final time = '${localStart.hour.toString().padLeft(2, '0')}:'
            '${localStart.minute.toString().padLeft(2, '0')}';
        final duration = _formatSbsSessionDuration(
            record.durationAt(record.endedAt ?? DateTime.now().toUtc()));
        return SbsCard(
          child: Row(children: [
            const Icon(Icons.computer_rounded,
                color: SbsPalette.accent, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(record.peerName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: SbsPalette.text,
                            fontWeight: FontWeight.w600)),
                    const SizedBox(height: 3),
                    Text('${record.peerId}  ·  $date às $time  ·  $duration',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: SbsPalette.secondaryText, fontSize: 11)),
                  ]),
            ),
            IconButton(
              tooltip: 'Conectar novamente',
              onPressed: () => connect(context, record.peerId),
              icon: const Icon(Icons.arrow_outward_rounded,
                  color: SbsPalette.accent, size: 18),
            ),
          ]),
        );
      },
    );
  }

  String _formatSbsSessionDuration(Duration duration) {
    final seconds = duration.inSeconds.clamp(0, 999999999);
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final remainder = seconds % 60;
    if (hours > 0) return '${hours}h ${minutes}min';
    if (minutes > 0) return '${minutes}min ${remainder}s';
    return '${remainder}s';
  }

  Future<void> _confirmClearSbsSessionHistory(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: SbsPalette.surface,
        title: const Text('Apagar histórico local?'),
        content: const Text(
            'As sessões concluídas serão removidas deste computador. Sessões abertas não serão encerradas.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await (await SbsSessionHistory.forCurrentUser()).clearCompleted();
      if (!mounted) return;
      setState(() => _sbsSessionHistory = const []);
    } catch (e) {
      debugPrint('SBS Desk: failed to clear session history: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível apagar o histórico.')),
      );
    }
  }

  Future<void> _loadSbsSessionHistory() async {
    if (_loadingSbsHistory || !mounted) return;
    _loadingSbsHistory = true;
    try {
      final records =
          await (await SbsSessionHistory.forCurrentUser()).completed();
      if (!mounted) return;
      final currentSignature = _sbsSessionHistory
          .map((record) => '${record.sessionId}:${record.endedAt}')
          .join('|');
      final nextSignature = records
          .map((record) => '${record.sessionId}:${record.endedAt}')
          .join('|');
      if (currentSignature != nextSignature) {
        setState(() => _sbsSessionHistory = records);
      } else if (_sbsSessionHistory.isEmpty) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('SBS Desk: failed to load session history: $e');
    } finally {
      _loadingSbsHistory = false;
    }
  }

  Future<void> _loadSbsOpenRemoteSessions() async {
    if (_loadingSbsRemoteSessions || !mounted) return;
    _loadingSbsRemoteSessions = true;
    try {
      final sessions = await rustDeskWinManager.getOpenRemoteSessions();
      if (!mounted) return;
      final currentSignature =
          _sbsOpenRemoteSessions.map((session) => session.key).join('|');
      final nextSignature = sessions.map((session) => session.key).join('|');
      if (currentSignature != nextSignature) {
        setState(() => _sbsOpenRemoteSessions = sessions);
      } else if (sessions.isEmpty) {
        setState(() {});
      }
    } catch (e) {
      debugPrint('SBS Desk: failed to load open remote sessions: $e');
    } finally {
      _loadingSbsRemoteSessions = false;
    }
  }

  Widget _buildSbsPeerList(BuildContext context, Peers peers,
      {bool compact = false, String query = ''}) {
    return AnimatedBuilder(
      animation: peers,
      builder: (context, _) {
        final normalizedQuery = query.toLowerCase();
        final visiblePeers = peers.peers.where((peer) {
          if (normalizedQuery.isEmpty) return true;
          return peer.id.toLowerCase().contains(normalizedQuery) ||
              peer.alias.toLowerCase().contains(normalizedQuery) ||
              peer.hostname.toLowerCase().contains(normalizedQuery) ||
              peer.username.toLowerCase().contains(normalizedQuery) ||
              peer.platform.toLowerCase().contains(normalizedQuery);
        }).toList();
        if (visiblePeers.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.devices_other_rounded,
                    color: SbsPalette.secondaryText, size: 22),
                const SizedBox(height: 6),
                Text(
                  peers.peers.isEmpty
                      ? identical(peers, gFFI.favoritePeersModel)
                          ? 'Nenhum favorito salvo ainda'
                          : 'Nenhum computador recente'
                      : 'Nenhum dispositivo corresponde à busca',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: SbsPalette.secondaryText, fontSize: 11),
                ),
              ]),
            ),
          );
        }
        return ListView.separated(
          padding: EdgeInsets.symmetric(vertical: compact ? 0 : 4),
          itemCount: visiblePeers.length,
          separatorBuilder: (_, __) =>
              const Divider(height: 1, color: SbsPalette.outline),
          itemBuilder: (context, index) {
            final peer = visiblePeers[index];
            final title = peer.alias.isNotEmpty
                ? peer.alias
                : peer.hostname.isNotEmpty
                    ? peer.hostname
                    : peer.username.isNotEmpty
                        ? peer.username
                        : peer.id;
            final subtitle = peer.id == title
                ? peer.platform
                : peer.platform.isEmpty
                    ? peer.id
                    : '${peer.id}  •  ${peer.platform}';
            return InkWell(
              borderRadius: BorderRadius.circular(9),
              onTap: () => connect(context, peer.id),
              child: Padding(
                padding: EdgeInsets.symmetric(
                    horizontal: compact ? 5 : 10, vertical: compact ? 4 : 9),
                child: Row(children: [
                  Container(
                    width: compact ? 30 : 38,
                    height: compact ? 30 : 38,
                    decoration: BoxDecoration(
                      color: SbsPalette.surface,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Center(
                          child: Icon(
                            peer.platform.toLowerCase().contains('windows')
                                ? Icons.desktop_windows_rounded
                                : Icons.devices_rounded,
                            color: SbsPalette.accent,
                            size: compact ? 16 : 19,
                          ),
                        ),
                        if (peer.online)
                          Positioned(
                            right: -1,
                            bottom: -1,
                            child: Tooltip(
                              message: 'Online na última verificação',
                              child: Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: SbsPalette.success,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: SbsPalette.card,
                                    width: 1.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: SbsPalette.text,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: SbsPalette.secondaryText, fontSize: 9)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: translate('Connect'),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => connect(context, peer.id),
                    icon: const Icon(Icons.arrow_forward_rounded,
                        color: SbsPalette.accent, size: 17),
                  ),
                  _peerActionsMenu(context, peer, peers),
                ]),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSbsPeerGrid(BuildContext context, Peers peers,
      {String query = ''}) {
    return AnimatedBuilder(
      animation: peers,
      builder: (context, _) {
        final normalizedQuery = query.toLowerCase();
        final visiblePeers = peers.peers.where((peer) {
          if (normalizedQuery.isEmpty) return true;
          return peer.id.toLowerCase().contains(normalizedQuery) ||
              peer.alias.toLowerCase().contains(normalizedQuery) ||
              peer.hostname.toLowerCase().contains(normalizedQuery) ||
              peer.username.toLowerCase().contains(normalizedQuery) ||
              peer.platform.toLowerCase().contains(normalizedQuery);
        }).toList();
        if (visiblePeers.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.devices_other_rounded,
                  color: SbsPalette.secondaryText, size: 22),
              const SizedBox(height: 6),
              Text(
                peers.peers.isEmpty
                    ? identical(peers, gFFI.favoritePeersModel)
                        ? 'Nenhum favorito salvo ainda'
                        : 'Nenhum computador recente'
                    : 'Nenhum dispositivo corresponde à busca',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: SbsPalette.secondaryText, fontSize: 11),
              ),
            ]),
          );
        }
        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
          itemCount: visiblePeers.length,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 320,
            mainAxisExtent: 176,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemBuilder: (context, index) {
            final peer = visiblePeers[index];
            final title = peer.alias.isNotEmpty
                ? peer.alias
                : peer.hostname.isNotEmpty
                    ? peer.hostname
                    : peer.username.isNotEmpty
                        ? peer.username
                        : peer.id;
            return SbsDeviceCard(
              name: title,
              id: peer.id,
              platform: peer.platform,
              online: peer.online,
              onConnect: () => connect(context, peer.id),
              actions: SizedBox(
                width: 34,
                height: 34,
                child: _peerActionsMenu(context, peer, peers),
              ),
            );
          },
        );
      },
    );
  }

  Widget _peerActionsMenu(BuildContext context, Peer peer, Peers peers) {
    final isFavoriteList = identical(peers, gFFI.favoritePeersModel);
    return PopupMenuButton<String>(
      tooltip: 'Ações do dispositivo',
      iconSize: 17,
      padding: EdgeInsets.zero,
      onSelected: (action) async {
        switch (action) {
          case 'rename':
            final oldAlias =
                await bind.mainGetPeerOption(id: peer.id, key: 'alias');
            renameDialog(
              oldName: oldAlias,
              onSubmit: (newAlias) async {
                if (newAlias == oldAlias) return;
                await bind.mainSetPeerAlias(id: peer.id, alias: newAlias);
                await bind.mainLoadRecentPeers();
                await bind.mainLoadFavPeers();
              },
            );
            break;
          case 'favorite':
            final favorites = (await bind.mainGetFav()).toList();
            if (isFavoriteList) {
              favorites.remove(peer.id);
            } else if (!favorites.contains(peer.id)) {
              favorites.add(peer.id);
            }
            await bind.mainStoreFav(favs: favorites);
            await bind.mainLoadFavPeers();
            await bind.mainLoadRecentPeers();
            break;
          case 'remove':
            deleteConfirmDialog(() async {
              if (isFavoriteList) {
                final favorites = (await bind.mainGetFav()).toList();
                favorites.remove(peer.id);
                await bind.mainStoreFav(favs: favorites);
                await bind.mainLoadFavPeers();
              } else {
                await bind.mainRemovePeer(id: peer.id);
                await bind.mainLoadRecentPeers();
              }
            }, translate(isFavoriteList ? 'Remove from Favorites' : 'Delete'));
            break;
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: 'rename',
          child: Row(children: [
            const Icon(Icons.edit_rounded, size: 17),
            const SizedBox(width: 9),
            Text(translate('Rename')),
          ]),
        ),
        if (!isFavoriteList)
          PopupMenuItem(
            value: 'favorite',
            child: Row(children: [
              const Icon(Icons.star_rounded, size: 17),
              const SizedBox(width: 9),
              Text(translate('Add to Favorites')),
            ]),
          ),
        PopupMenuItem(
          value: 'remove',
          child: Row(children: [
            const Icon(Icons.delete_outline_rounded,
                size: 17, color: SbsPalette.error),
            const SizedBox(width: 9),
            Text(
                translate(isFavoriteList ? 'Remove from Favorites' : 'Delete')),
          ]),
        ),
      ],
    );
  }

  Widget _deviceFilterButton(String label, bool selected, VoidCallback onTap) =>
      OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          foregroundColor:
              selected ? SbsPalette.text : SbsPalette.secondaryText,
          backgroundColor: selected ? SbsPalette.surface : Colors.transparent,
          side: BorderSide(
              color: selected ? SbsPalette.primary : SbsPalette.outline),
        ),
        child: Text(label),
      );

  Widget _deviceViewModeButton({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback onPressed,
  }) =>
      IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        style: IconButton.styleFrom(
          foregroundColor:
              selected ? SbsPalette.text : SbsPalette.secondaryText,
          backgroundColor: selected ? SbsPalette.card : Colors.transparent,
          side: BorderSide(
              color: selected ? SbsPalette.primary : SbsPalette.outline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        icon: Icon(icon, size: 18),
      );

  Future<void> _querySbsPeerOnlines() async {
    if (!mounted ||
        _sbsSection != _SbsSection.devices ||
        _queryingSbsPeerStatus) {
      return;
    }
    final peers =
        _showFavoriteDevices ? gFFI.favoritePeersModel : gFFI.recentPeersModel;
    final query = _deviceSearchQuery.toLowerCase();
    final ids = peers.peers
        .where((peer) {
          if (query.isEmpty) return true;
          return peer.id.toLowerCase().contains(query) ||
              peer.alias.toLowerCase().contains(query) ||
              peer.hostname.toLowerCase().contains(query) ||
              peer.username.toLowerCase().contains(query) ||
              peer.platform.toLowerCase().contains(query);
        })
        .take(100)
        .map((peer) => peer.id)
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) return;

    _queryingSbsPeerStatus = true;
    try {
      await bind.queryOnlines(ids: ids);
    } catch (error) {
      debugPrint('SBS Desk peer status query failed: $error');
    } finally {
      _queryingSbsPeerStatus = false;
    }
  }

  Widget _buildSbsDashboard(BuildContext context) {
    return SingleChildScrollView(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Wrap(spacing: 12, runSpacing: 12, children: [
          Obx(() {
            final status = svcStopped.value
                ? SvcStatus.notReady
                : stateGlobal.svcStatus.value;
            final statusLabel = status == SvcStatus.ready
                ? 'Conectado'
                : status == SvcStatus.connecting
                    ? 'Conectando'
                    : svcStopped.value
                        ? 'Serviço parado'
                        : 'Indisponível';
            final statusColor = status == SvcStatus.ready
                ? SbsPalette.success
                : status == SvcStatus.connecting
                    ? SbsPalette.warning
                    : SbsPalette.error;
            return _buildDashboardMetric(
                'Servidor de ID', statusLabel, Icons.hub_rounded,
                status: SbsStatusPill(label: statusLabel, color: statusColor));
          }),
          Obx(() => _buildDashboardMetric(
              'Sessões ativas',
              '${stateGlobal.videoConnCount.value}',
              Icons.cast_connected_rounded)),
          Consumer<ServerModel>(
            builder: (context, serverModel, _) => _buildDashboardMetric(
                'Este computador',
                serverModel.serverId.text,
                Icons.desktop_windows_rounded),
          ),
        ]),
        const SizedBox(height: 20),
        const Text('Ações rápidas',
            style: TextStyle(
                color: SbsPalette.text,
                fontSize: 14,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          _quickAction('Iniciar conexão', Icons.add_link_rounded,
              _SbsSection.newConnection),
          _quickAction('Meu computador', Icons.desktop_windows_rounded,
              _SbsSection.myComputer),
          _quickAction(
              'Dispositivos', Icons.devices_rounded, _SbsSection.devices),
          _quickAction(
              'Atividade', Icons.history_rounded, _SbsSection.sessions),
        ]),
        const SizedBox(height: 20),
        const Text('Computadores recentes',
            style: TextStyle(
                color: SbsPalette.text,
                fontSize: 14,
                fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SizedBox(
          height: 240,
          child: SbsCard(
            padding: const EdgeInsets.all(8),
            child: _buildSbsPeerList(context, gFFI.recentPeersModel),
          ),
        ),
      ]),
    );
  }

  Widget _buildDashboardMetric(String title, String value, IconData icon,
          {Widget? status}) =>
      SizedBox(
        width: 205,
        child: SbsCard(
          padding: const EdgeInsets.all(14),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, size: 18, color: SbsPalette.accent),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      color: SbsPalette.secondaryText, fontSize: 11)),
            ]),
            const SizedBox(height: 12),
            status ??
                Text(value,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: SbsPalette.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
          ]),
        ),
      );

  Widget _quickAction(String label, IconData icon, _SbsSection section) =>
      OutlinedButton.icon(
        onPressed: () => setState(() => _sbsSection = section),
        icon: Icon(icon, size: 17),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: SbsPalette.text,
          side: const BorderSide(color: SbsPalette.outline),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );

  Widget _buildSbsWorkspace(BuildContext context) {
    String title;
    String subtitle;
    switch (_sbsSection) {
      case _SbsSection.overview:
        title = 'Central de Acesso Remoto';
        subtitle = 'Resumo deste computador e atalhos de atendimento';
        break;
      case _SbsSection.newConnection:
        title = 'Nova conexão';
        subtitle = 'Inicie uma sessão usando o ID remoto';
        break;
      case _SbsSection.myComputer:
        title = 'Meu computador';
        subtitle = 'Identidade e disponibilidade deste dispositivo';
        break;
      case _SbsSection.devices:
        title = 'Dispositivos';
        subtitle = 'Computadores recentes e favoritos';
        break;
      case _SbsSection.sessions:
        title = 'Atividade';
        subtitle = 'Sessões ativas e computadores usados recentemente';
        break;
      case _SbsSection.security:
        title = 'Segurança';
        subtitle = 'Autorização e permissões do cliente';
        break;
      case _SbsSection.settings:
        title = 'Configurações';
        subtitle = 'Preferências e parâmetros técnicos';
        break;
      case _SbsSection.navigation:
        title = 'Mais opções';
        subtitle = 'Acesse as demais áreas do SBS Desk';
        break;
    }
    final width = MediaQuery.sizeOf(context).width;
    final horizontalPadding = width < 1000 ? 16.0 : 24.0;
    return Padding(
      padding:
          EdgeInsets.fromLTRB(horizontalPadding, 20, horizontalPadding, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 60,
          child: Row(children: [
            Expanded(
              child: SbsWindowDragArea(
                child: Row(children: [
                  Expanded(
                      child:
                          SbsSectionHeading(title: title, subtitle: subtitle)),
                  const Icon(Icons.drag_indicator,
                      size: 20, color: SbsPalette.secondaryText),
                  const SizedBox(width: 8),
                ]),
              ),
            ),
            IconButton(
              tooltip: 'Voltar ao início',
              onPressed: () =>
                  setState(() => _sbsSection = _SbsSection.overview),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        Expanded(child: _buildSbsSectionContent(context)),
      ]),
    );
  }

  Widget _buildSbsWorkspaceLegacy(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 22, 26, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Acesso remoto',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 5),
          Text(
            'Conecte-se por ID ou selecione um dispositivo na sua lista.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Theme.of(context).dividerColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: ConnectionPage(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBlock({required Widget child}) {
    final isSbsDesk = bind.mainGetAppNameSync() == 'SBS Desk';
    return buildRemoteBlock(
      block: _block,
      mask: false,
      use: () async =>
          stateGlobal.videoConnCount.value > 0 && await canBeBlocked(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (!isSbsDesk)
            Obx(() => _block.value
                ? Positioned.fill(
                    child: ColoredBox(
                      color: const Color(0xF20B1220),
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.all(28),
                          constraints: const BoxConstraints(maxWidth: 420),
                          decoration: BoxDecoration(
                            color: SbsPalette.surface,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: SbsPalette.outline),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.shield_rounded,
                                size: 34,
                                color: SbsPalette.accent,
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Interface protegida',
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleLarge
                                    ?.copyWith(fontSize: 18),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Os controles locais ficam pausados durante a sessão remota.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                : const SizedBox.shrink()),
        ],
      ),
    );
  }

  Widget buildLeftPane(BuildContext context) {
    final isIncomingOnly = bind.isIncomingOnly();
    final isOutgoingOnly = bind.isOutgoingOnly();
    final children = <Widget>[
      if (!isOutgoingOnly) buildPresetPasswordWarning(),
      if (bind.isCustomClient())
        Align(
          alignment: Alignment.center,
          child: loadPowered(context),
        ),
      Align(
        alignment: Alignment.center,
        child: loadLogo(),
      ),
      buildTip(context),
      if (!isOutgoingOnly) buildIDBoard(context),
      if (!isOutgoingOnly) buildPasswordBoard(context),
      FutureBuilder<Widget>(
        future: Future.value(
            Obx(() => buildHelpCards(stateGlobal.updateUrl.value))),
        builder: (_, data) {
          if (data.hasData) {
            if (isIncomingOnly) {
              if (isInHomePage()) {
                Future.delayed(Duration(milliseconds: 300), () {
                  _updateWindowSize();
                });
              }
            }
            return data.data!;
          } else {
            return const Offstage();
          }
        },
      ),
    ];
    if (isIncomingOnly) {
      children.addAll([
        Divider(),
        OnlineStatusWidget(
          onSvcStatusChanged: () {
            if (isInHomePage()) {
              Future.delayed(Duration(milliseconds: 300), () {
                _updateWindowSize();
              });
            }
          },
        ).marginOnly(bottom: 6, right: 6)
      ]);
    }
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    return ChangeNotifierProvider.value(
      value: gFFI.serverModel,
      child: Container(
        width: isIncomingOnly ? 320.0 : 286.0,
        color: Theme.of(context).colorScheme.surface,
        child: Stack(
          children: [
            Column(
              children: [
                SingleChildScrollView(
                  controller: _leftPaneScrollController,
                  child: Column(
                    key: _childKey,
                    children: children,
                  ),
                ),
                Expanded(child: Container())
              ],
            ),
            if (isOutgoingOnly)
              Positioned(
                bottom: 6,
                left: 12,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    child: Obx(
                      () => Icon(
                        Icons.settings,
                        color: _editHover.value
                            ? textColor
                            : Colors.grey.withOpacity(0.5),
                        size: 22,
                      ),
                    ),
                    onTap: () => {
                      if (DesktopSettingPage.tabKeys.isNotEmpty)
                        {
                          DesktopSettingPage.switch2page(
                              DesktopSettingPage.tabKeys[0])
                        }
                    },
                    onHover: (value) => _editHover.value = value,
                  ),
                ),
              )
          ],
        ),
      ),
    );
  }

  buildRightPane(BuildContext context) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: ConnectionPage(),
    );
  }

  buildIDBoard(BuildContext context) {
    final model = gFFI.serverModel;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'ID SBS',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).hintColor,
                        letterSpacing: 0.45,
                      ),
                ),
              ),
              buildPopupMenu(context),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onDoubleTap: () {
                    Clipboard.setData(ClipboardData(text: model.serverId.text));
                    if (bind.mainGetAppNameSync() != 'SBS Desk') {
                      showToast(translate('Copied'));
                    }
                  },
                  child: TextFormField(
                    controller: model.serverId,
                    readOnly: true,
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 25,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ).workaroundFreezeLinuxMint(),
                ),
              ),
              IconButton(
                tooltip: translate('Copy ID'),
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: model.serverId.text));
                  if (bind.mainGetAppNameSync() != 'SBS Desk') {
                    showToast(translate('Copied'));
                  }
                },
                icon: const Icon(Icons.copy_rounded, size: 17),
              ),
            ],
          ),
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: SbsPalette.success,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                translate('desk_tip'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget buildPopupMenu(BuildContext context) {
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    RxBool hover = false.obs;
    return InkWell(
      onTap: DesktopTabPage.onAddSetting,
      child: Tooltip(
        message: translate('Settings'),
        child: Obx(
          () => CircleAvatar(
            radius: 15,
            backgroundColor: hover.value
                ? Theme.of(context).scaffoldBackgroundColor
                : Theme.of(context).colorScheme.surface,
            child: Icon(
              Icons.more_vert_outlined,
              size: 20,
              color: hover.value ? textColor : textColor?.withOpacity(0.5),
            ),
          ),
        ),
      ),
      onHover: (value) => hover.value = value,
    );
  }

  buildPasswordBoard(BuildContext context) {
    return ChangeNotifierProvider.value(
        value: gFFI.serverModel,
        child: Consumer<ServerModel>(
          builder: (context, model, child) {
            return buildPasswordBoard2(context, model);
          },
        ));
  }

  buildPasswordBoard2(BuildContext context, ServerModel model) {
    RxBool refreshHover = false.obs;
    RxBool editHover = false.obs;
    final textColor = Theme.of(context).textTheme.titleLarge?.color;
    final showOneTime = model.approveMode != 'click' &&
        model.verificationMethod != kUsePermanentPassword;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AutoSizeText(
                  translate("One-time Password"),
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).hintColor,
                      ),
                  maxLines: 1,
                ),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onDoubleTap: () {
                          if (showOneTime) {
                            Clipboard.setData(
                                ClipboardData(text: model.serverPasswd.text));
                            if (bind.mainGetAppNameSync() != 'SBS Desk') {
                              showToast(translate("Copied"));
                            }
                          }
                        },
                        child: TextFormField(
                          controller: model.serverPasswd,
                          readOnly: true,
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            contentPadding: EdgeInsets.only(top: 10, bottom: 6),
                          ),
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.8,
                                  ),
                        ).workaroundFreezeLinuxMint(),
                      ),
                    ),
                    if (showOneTime)
                      AnimatedRotationWidget(
                        onPressed: () => bind.mainUpdateTemporaryPassword(),
                        child: Tooltip(
                          message: translate('Refresh Password'),
                          child: Obx(() => RotatedBox(
                              quarterTurns: 2,
                              child: Icon(
                                Icons.refresh_rounded,
                                color: refreshHover.value
                                    ? MyTheme.accent
                                    : textColor?.withOpacity(0.55),
                                size: 20,
                              ))),
                        ),
                        onHover: (value) => refreshHover.value = value,
                      ).marginOnly(right: 8, top: 4),
                    if (!bind.isDisableSettings())
                      InkWell(
                        child: Tooltip(
                          message: translate('Change Password'),
                          child: Obx(
                            () => Icon(
                              Icons.edit_outlined,
                              color: editHover.value
                                  ? MyTheme.accent
                                  : textColor?.withOpacity(0.55),
                              size: 18,
                            ).marginOnly(right: 8, top: 4),
                          ),
                        ),
                        onTap: () => DesktopSettingPage.switch2page(
                            SettingsTabKey.safety),
                        onHover: (value) => editHover.value = value,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  buildTip(BuildContext context) {
    final isOutgoingOnly = bind.isOutgoingOnly();
    return Padding(
      padding:
          const EdgeInsets.only(left: 20.0, right: 16, top: 16.0, bottom: 5),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              if (!isOutgoingOnly)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    translate("Your Desktop"),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
            ],
          ),
          SizedBox(
            height: 10.0,
          ),
          if (!isOutgoingOnly)
            Text(
              translate("desk_tip"),
              overflow: TextOverflow.clip,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          if (isOutgoingOnly)
            Text(
              translate("outgoing_only_desk_tip"),
              overflow: TextOverflow.clip,
              style: Theme.of(context).textTheme.bodySmall,
            ),
        ],
      ),
    );
  }

  Widget buildHelpCards(String updateUrl) {
    if (!bind.isCustomClient() &&
        updateUrl.isNotEmpty &&
        !isCardClosed &&
        bind.mainUriPrefixSync().contains('rustdesk')) {
      final isToUpdate = (isWindows || isMacOS) && bind.mainIsInstalled();
      String btnText = isToUpdate ? 'Update' : 'Download';
      GestureTapCallback onPressed = () async {
        final Uri url = Uri.parse('https://rustdesk.com/download');
        await launchUrl(url);
      };
      if (isToUpdate) {
        onPressed = () {
          handleUpdate(updateUrl);
        };
      }
      return buildInstallCard(
          "Status",
          "${translate("new-version-of-{${bind.mainGetAppNameSync()}}-tip")} (${bind.mainGetNewVersion()}).",
          btnText,
          onPressed,
          closeButton: true,
          help: isToUpdate ? 'Changelog' : null,
          link: isToUpdate
              ? 'https://github.com/rustdesk/rustdesk/releases/tag/${bind.mainGetNewVersion()}'
              : null);
    }
    if (systemError.isNotEmpty) {
      return buildInstallCard("", systemError, "", () {});
    }

    if (isWindows && !bind.isDisableInstallation()) {
      if (!bind.mainIsInstalled()) {
        return buildInstallCard(
            "", bind.isOutgoingOnly() ? "" : "install_tip", "Install",
            () async {
          await rustDeskWinManager.closeAllSubWindows();
          bind.mainGotoInstall();
        });
      } else if (bind.mainIsInstalledLowerVersion()) {
        return buildInstallCard(
            "Status", "Your installation is lower version.", "Click to upgrade",
            () async {
          await rustDeskWinManager.closeAllSubWindows();
          bind.mainUpdateMe();
        });
      }
    } else if (isMacOS) {
      final isOutgoingOnly = bind.isOutgoingOnly();
      if (!(isOutgoingOnly || bind.mainIsCanScreenRecording(prompt: false))) {
        return buildInstallCard("Permissions", "config_screen", "Configure",
            () async {
          bind.mainIsCanScreenRecording(prompt: true);
          // macOS shows the request prompt only once per app, so later
          // presses would do nothing without opening the settings pane.
          launchUrl(Uri.parse(
              'x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture'));
          watchIsCanScreenRecording = true;
        }, help: 'Help', link: translate("doc_mac_permission"));
      } else if (!isOutgoingOnly && !bind.mainIsProcessTrusted(prompt: false)) {
        return buildInstallCard("Permissions", "config_acc", "Configure",
            () async {
          bind.mainIsProcessTrusted(prompt: true);
          watchIsProcessTrust = true;
        }, help: 'Help', link: translate("doc_mac_permission"));
      } else if (!bind.mainIsCanInputMonitoring(prompt: false)) {
        return buildInstallCard("Permissions", "config_input", "Configure",
            () async {
          bind.mainIsCanInputMonitoring(prompt: true);
          watchIsInputMonitoring = true;
        }, help: 'Help', link: translate("doc_mac_permission"));
      } else if (!isOutgoingOnly &&
          !svcStopped.value &&
          bind.mainIsInstalled() &&
          !bind.mainIsInstalledDaemon(prompt: false)) {
        return buildInstallCard("", "install_daemon_tip", "Install", () async {
          bind.mainIsInstalledDaemon(prompt: true);
        });
      }
      //// Disable microphone configuration for macOS. We will request the permission when needed.
      // else if ((await osxCanRecordAudio() !=
      //     PermissionAuthorizeType.authorized)) {
      //   return buildInstallCard("Permissions", "config_microphone", "Configure",
      //       () async {
      //     osxRequestAudio();
      //     watchIsCanRecordAudio = true;
      //   });
      // }
    } else if (isLinux) {
      if (bind.isOutgoingOnly()) {
        return Container();
      }
      final LinuxCards = <Widget>[];
      if (bind.isSelinuxEnforcing()) {
        // Check is SELinux enforcing, but show user a tip of is SELinux enabled for simple.
        final keyShowSelinuxHelpTip = "show-selinux-help-tip";
        if (bind.mainGetLocalOption(key: keyShowSelinuxHelpTip) != 'N') {
          LinuxCards.add(buildInstallCard(
            "Warning",
            "selinux_tip",
            "",
            () async {},
            marginTop: LinuxCards.isEmpty ? 20.0 : 5.0,
            help: 'Help',
            link:
                'https://rustdesk.com/docs/en/client/linux/#permissions-issue',
            closeButton: true,
            closeOption: keyShowSelinuxHelpTip,
          ));
        }
      }
      if (bind.mainCurrentIsWayland()) {
        LinuxCards.add(buildInstallCard(
            "Warning", "wayland_experiment_tip", "", () async {},
            marginTop: LinuxCards.isEmpty ? 20.0 : 5.0,
            help: 'Help',
            link: 'https://rustdesk.com/docs/en/client/linux/#x11-required'));
      } else if (bind.mainIsLoginWayland()) {
        LinuxCards.add(buildInstallCard("Warning",
            "Login screen using Wayland is not supported", "", () async {},
            marginTop: LinuxCards.isEmpty ? 20.0 : 5.0,
            help: 'Help',
            link: 'https://rustdesk.com/docs/en/client/linux/#login-screen'));
      }
      if (LinuxCards.isNotEmpty) {
        return Column(
          children: LinuxCards,
        );
      }
    }
    if (bind.isIncomingOnly()) {
      final quitButtonText =
          bind.mainGetBuildinOption(key: kOptionQuitButtonText).trim();
      return Align(
        alignment: Alignment.centerRight,
        child: OutlinedButton(
          onPressed: () {
            SystemNavigator.pop(); // Close the application
            // https://github.com/flutter/flutter/issues/66631
            if (isWindows) {
              exit(0);
            }
          },
          child:
              Text(quitButtonText.isEmpty ? translate('Quit') : quitButtonText),
        ),
      ).marginAll(14);
    }
    return Container();
  }

  Widget buildInstallCard(String title, String content, String btnText,
      GestureTapCallback onPressed,
      {double marginTop = 20.0,
      String? help,
      String? link,
      bool? closeButton,
      String? closeOption}) {
    if (bind.mainGetBuildinOption(key: kOptionHideHelpCards) == 'Y' &&
        content != 'install_daemon_tip') {
      return const SizedBox();
    }
    void closeCard() async {
      if (closeOption != null) {
        await bind.mainSetLocalOption(key: closeOption, value: 'N');
        if (bind.mainGetLocalOption(key: closeOption) == 'N') {
          setState(() {
            isCardClosed = true;
          });
        }
      } else {
        setState(() {
          isCardClosed = true;
        });
      }
    }

    return Stack(
      children: [
        Container(
          margin: EdgeInsets.fromLTRB(
              0, marginTop, 0, bind.isIncomingOnly() ? marginTop : 0),
          child: Container(
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  Color.fromARGB(255, 226, 66, 188),
                  Color.fromARGB(255, 244, 114, 124),
                ],
              )),
              padding: EdgeInsets.all(20),
              child: Column(
                  mainAxisAlignment: MainAxisAlignment.start,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: (title.isNotEmpty
                          ? <Widget>[
                              Center(
                                  child: Text(
                                translate(title),
                                style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15),
                              ).marginOnly(bottom: 6)),
                            ]
                          : <Widget>[]) +
                      <Widget>[
                        if (content.isNotEmpty)
                          Text(
                            translate(content),
                            style: TextStyle(
                                height: 1.5,
                                color: Colors.white,
                                fontWeight: FontWeight.normal,
                                fontSize: 13),
                          ).marginOnly(bottom: 20)
                      ] +
                      (btnText.isNotEmpty
                          ? <Widget>[
                              Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    FixedWidthButton(
                                      width: 150,
                                      padding: 8,
                                      isOutline: true,
                                      text: translate(btnText),
                                      textColor: Colors.white,
                                      borderColor: Colors.white,
                                      textSize: 20,
                                      radius: 10,
                                      onTap: onPressed,
                                    )
                                  ])
                            ]
                          : <Widget>[]) +
                      (help != null
                          ? <Widget>[
                              Center(
                                  child: InkWell(
                                      onTap: () async =>
                                          await launchUrl(Uri.parse(link!)),
                                      child: Text(
                                        translate(help),
                                        style: TextStyle(
                                            decoration:
                                                TextDecoration.underline,
                                            color: Colors.white,
                                            fontSize: 12),
                                      )).marginOnly(top: 6)),
                            ]
                          : <Widget>[]))),
        ),
        if (closeButton != null && closeButton == true)
          Positioned(
            top: 18,
            right: 0,
            child: IconButton(
              icon: Icon(
                Icons.close,
                color: Colors.white,
                size: 20,
              ),
              onPressed: closeCard,
            ),
          ),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    if (bind.mainGetAppNameSync() == 'SBS Desk') {
      unawaited(bind.mainLoadRecentPeers());
      unawaited(bind.mainLoadFavPeers());
      unawaited(_loadSbsSessionHistory());
      unawaited(_loadSbsOpenRemoteSessions());
      _sbsActivityTimer = Timer.periodic(const Duration(seconds: 3), (_) {
        if (_sbsSection == _SbsSection.sessions) {
          unawaited(_loadSbsSessionHistory());
          unawaited(_loadSbsOpenRemoteSessions());
        }
      });
      _sbsPeerStatusTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (_sbsSection == _SbsSection.devices) {
          unawaited(_querySbsPeerOnlines());
        }
      });
    }
    _updateTimer = periodic_immediate(const Duration(seconds: 1), () async {
      await gFFI.serverModel.fetchID();
      if (bind.mainGetAppNameSync() == 'SBS Desk') {
        final serverModel = gFFI.serverModel;
        final status = svcStatusFromServerCode(serverModel.connectStatus);
        if (stateGlobal.svcStatus.value != status) {
          stateGlobal.svcStatus.value = status;
        }
        if (stateGlobal.videoConnCount.value != serverModel.videoConnCount) {
          stateGlobal.videoConnCount.value = serverModel.videoConnCount;
        }
      }
      final error = await bind.mainGetError();
      if (systemError != error) {
        systemError = error;
        setState(() {});
      }
      final v = await mainGetBoolOption(kOptionStopService);
      if (v != svcStopped.value) {
        svcStopped.value = v;
        setState(() {});
      }
      if (watchIsCanScreenRecording) {
        if (bind.mainIsCanScreenRecording(prompt: false)) {
          watchIsCanScreenRecording = false;
          setState(() {});
        }
      }
      if (watchIsProcessTrust) {
        if (bind.mainIsProcessTrusted(prompt: false)) {
          watchIsProcessTrust = false;
          setState(() {});
        }
      }
      if (watchIsInputMonitoring) {
        if (bind.mainIsCanInputMonitoring(prompt: false)) {
          watchIsInputMonitoring = false;
          // Do not notify for now.
          // Monitoring may not take effect until the process is restarted.
          // rustDeskWinManager.call(
          //     WindowType.RemoteDesktop, kWindowDisableGrabKeyboard, '');
          setState(() {});
        }
      }
      if (watchIsCanRecordAudio) {
        if (isMacOS) {
          Future.microtask(() async {
            if ((await osxCanRecordAudio() ==
                PermissionAuthorizeType.authorized)) {
              watchIsCanRecordAudio = false;
              setState(() {});
            }
          });
        } else {
          watchIsCanRecordAudio = false;
          setState(() {});
        }
      }
    });
    Get.put<RxBool>(svcStopped, tag: 'stop-service');
    rustDeskWinManager.registerActiveWindowListener(onActiveWindowChanged);

    screenToMap(window_size.Screen screen) => {
          'frame': {
            'l': screen.frame.left,
            't': screen.frame.top,
            'r': screen.frame.right,
            'b': screen.frame.bottom,
          },
          'visibleFrame': {
            'l': screen.visibleFrame.left,
            't': screen.visibleFrame.top,
            'r': screen.visibleFrame.right,
            'b': screen.visibleFrame.bottom,
          },
          'scaleFactor': screen.scaleFactor,
        };

    bool isChattyMethod(String methodName) {
      switch (methodName) {
        case kWindowBumpMouse:
          return true;
      }

      return false;
    }

    rustDeskWinManager.setMethodHandler((call, fromWindowId) async {
      if (!isChattyMethod(call.method)) {
        debugPrint(
            "[Main] call ${call.method} with args ${call.arguments} from window $fromWindowId");
      }
      if (call.method == kWindowMainWindowOnTop) {
        windowOnTop(null);
      } else if (call.method == kWindowRefreshCurrentUser) {
        gFFI.userModel.refreshCurrentUser();
      } else if (call.method == kWindowGetScreenList) {
        return jsonEncode(
            (await window_size.getScreenList()).map(screenToMap).toList());
      } else if (call.method == kWindowActionRebuild) {
        reloadCurrentWindow();
      } else if (call.method == kWindowEventShow) {
        await rustDeskWinManager.registerActiveWindow(call.arguments["id"]);
      } else if (call.method == kWindowEventHide) {
        await rustDeskWinManager.unregisterActiveWindow(call.arguments['id']);
      } else if (call.method == kWindowConnect) {
        await connectMainDesktop(
          call.arguments['id'],
          isFileTransfer: call.arguments['isFileTransfer'],
          isViewCamera: call.arguments['isViewCamera'],
          isTerminal: call.arguments['isTerminal'],
          isTcpTunneling: call.arguments['isTcpTunneling'],
          isRDP: call.arguments['isRDP'],
          password: call.arguments['password'],
          forceRelay: call.arguments['forceRelay'],
          connToken: call.arguments['connToken'],
          loginMethod: call.arguments['loginMethod'] ?? '',
        );
      } else if (call.method == kWindowBumpMouse) {
        return RdPlatformChannel.instance
            .bumpMouse(dx: call.arguments['dx'], dy: call.arguments['dy']);
      } else if (call.method == kWindowEventMoveTabToNewWindow) {
        final args = call.arguments.split(',');
        int? windowId;
        try {
          windowId = int.parse(args[0]);
        } catch (e) {
          debugPrint("Failed to parse window id '${call.arguments}': $e");
        }
        WindowType? windowType;
        try {
          windowType = WindowType.values.byName(args[3]);
        } catch (e) {
          debugPrint("Failed to parse window type '${call.arguments}': $e");
        }
        if (windowId != null && windowType != null) {
          await rustDeskWinManager.moveTabToNewWindow(
              windowId, args[1], args[2], windowType);
        }
      } else if (call.method == kWindowEventOpenMonitorSession) {
        final args = jsonDecode(call.arguments);
        final windowId = args['window_id'] as int;
        final peerId = args['peer_id'] as String;
        final display = args['display'] as int;
        final displayCount = args['display_count'] as int;
        final windowType = args['window_type'] as int;
        final screenRect = parseParamScreenRect(args);
        await rustDeskWinManager.openMonitorSession(
            windowId, peerId, display, displayCount, screenRect, windowType);
      } else if (call.method == kWindowEventRemoteWindowCoords) {
        final windowId = int.tryParse(call.arguments);
        if (windowId != null) {
          return jsonEncode(
              await rustDeskWinManager.getOtherRemoteWindowCoords(windowId));
        }
      }
    });
    _uniLinksSubscription = listenUniLinks();

    if (bind.isIncomingOnly()) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _updateWindowSize();
      });
    }
    WidgetsBinding.instance.addObserver(this);
  }

  _updateWindowSize() {
    RenderObject? renderObject = _childKey.currentContext?.findRenderObject();
    if (renderObject == null) {
      return;
    }
    if (renderObject is RenderBox) {
      final size = renderObject.size;
      if (size != imcomingOnlyHomeSize) {
        imcomingOnlyHomeSize = size;
        windowManager.setSize(getIncomingOnlyHomeSize());
      }
    }
  }

  @override
  void dispose() {
    _uniLinksSubscription?.cancel();
    Get.delete<RxBool>(tag: 'stop-service');
    _updateTimer?.cancel();
    _sbsPeerStatusTimer?.cancel();
    _sbsActivityTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.resumed) {
      shouldBeBlocked(_block, canBeBlocked);
    }
  }
}

void setPasswordDialog({VoidCallback? notEmptyCallback}) async {
  final p0 = TextEditingController(text: "");
  final p1 = TextEditingController(text: "");
  var errMsg0 = "";
  var errMsg1 = "";
  final localPasswordSet =
      (await bind.mainGetCommon(key: "local-permanent-password-set")) == "true";
  final permanentPasswordSet =
      (await bind.mainGetCommon(key: "permanent-password-set")) == "true";
  final presetPassword = permanentPasswordSet && !localPasswordSet;
  var canSubmit = false;
  final RxString rxPass = "".obs;
  final rules = [
    DigitValidationRule(),
    UppercaseValidationRule(),
    LowercaseValidationRule(),
    // SpecialCharacterValidationRule(),
    MinCharactersValidationRule(8),
  ];
  final maxLength = bind.mainMaxEncryptLen();
  final statusTip = localPasswordSet
      ? translate('password-hidden-tip')
      : (presetPassword ? translate('preset-password-in-use-tip') : '');
  final showStatusTipOnMobile =
      statusTip.isNotEmpty && !isDesktop && !isWebDesktop;

  gFFI.dialogManager.show((setState, close, context) {
    updateCanSubmit() {
      canSubmit = p0.text.trim().isNotEmpty || p1.text.trim().isNotEmpty;
    }

    submit() async {
      if (!canSubmit) {
        return;
      }
      setState(() {
        errMsg0 = "";
        errMsg1 = "";
      });
      final pass = p0.text.trim();
      if (pass.isNotEmpty) {
        final Iterable violations = rules.where((r) => !r.validate(pass));
        if (violations.isNotEmpty) {
          setState(() {
            errMsg0 =
                '${translate('Prompt')}: ${violations.map((r) => r.name).join(', ')}';
          });
          return;
        }
      }
      if (p1.text.trim() != pass) {
        setState(() {
          errMsg1 =
              '${translate('Prompt')}: ${translate("The confirmation is not identical.")}';
        });
        return;
      }
      final ok = await bind.mainSetPermanentPasswordWithResult(password: pass);
      if (!ok) {
        setState(() {
          errMsg0 = '${translate('Prompt')}: ${translate("Failed")}';
        });
        return;
      }
      if (pass.isNotEmpty) {
        notEmptyCallback?.call();
      }
      close();
    }

    return CustomAlertDialog(
      title: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.key, color: MyTheme.accent),
          Text(translate("Set Password")).paddingOnly(left: 10),
        ],
      ),
      content: ConstrainedBox(
        constraints: BoxConstraints(
          minWidth: bind.mainGetAppNameSync() == 'SBS Desk' ? 0 : 500,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: showStatusTipOnMobile ? 0.0 : 6.0,
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: translate('Password'),
                        errorText: errMsg0.isNotEmpty ? errMsg0 : null),
                    controller: p0,
                    autofocus: true,
                    onChanged: (value) {
                      rxPass.value = value.trim();
                      setState(() {
                        errMsg0 = '';
                        updateCanSubmit();
                      });
                    },
                    maxLength: maxLength,
                  ).workaroundFreezeLinuxMint(),
                ),
              ],
            ),
            Row(
              children: [
                Expanded(child: PasswordStrengthIndicator(password: rxPass)),
              ],
            ).marginOnly(top: 2, bottom: showStatusTipOnMobile ? 2 : 8),
            SizedBox(
              height: showStatusTipOnMobile ? 0.0 : 8.0,
            ),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    obscureText: true,
                    decoration: InputDecoration(
                        labelText: translate('Confirmation'),
                        errorText: errMsg1.isNotEmpty ? errMsg1 : null),
                    controller: p1,
                    onChanged: (value) {
                      setState(() {
                        errMsg1 = '';
                        updateCanSubmit();
                      });
                    },
                    maxLength: maxLength,
                  ).workaroundFreezeLinuxMint(),
                ),
              ],
            ),
            if (statusTip.isNotEmpty)
              Row(
                children: [
                  Icon(Icons.info, color: Colors.amber, size: 18)
                      .marginOnly(right: 6),
                  Expanded(
                      child: Text(
                    statusTip,
                    style: const TextStyle(fontSize: 13, height: 1.1),
                  ))
                ],
              ).marginOnly(top: 6, bottom: 2),
            SizedBox(
              height: showStatusTipOnMobile ? 0.0 : 8.0,
            ),
            Obx(() => Wrap(
                  runSpacing: showStatusTipOnMobile ? 2.0 : 8.0,
                  spacing: 4,
                  children: rules.map((e) {
                    var checked = e.validate(rxPass.value.trim());
                    return Chip(
                        label: Text(
                          e.name,
                          style: TextStyle(
                              color: checked
                                  ? SbsPalette.primary
                                  : Color.fromARGB(255, 198, 86, 157)),
                        ),
                        backgroundColor: checked
                            ? SbsPalette.surface
                            : Color.fromARGB(255, 247, 205, 232));
                  }).toList(),
                ))
          ],
        ),
      ),
      actions: (() {
        final cancelButton = dialogButton(
          "Cancel",
          icon: Icon(Icons.close_rounded),
          onPressed: close,
          isOutline: true,
        );
        final removeButton = dialogButton(
          "Remove",
          icon: Icon(Icons.delete_outline_rounded),
          onPressed: () async {
            setState(() {
              errMsg0 = "";
              errMsg1 = "";
            });
            final ok =
                await bind.mainSetPermanentPasswordWithResult(password: "");
            if (!ok) {
              setState(() {
                errMsg0 = '${translate('Prompt')}: ${translate("Failed")}';
              });
              return;
            }
            close();
          },
          buttonStyle: ButtonStyle(
              backgroundColor: MaterialStatePropertyAll(Colors.red)),
        );
        final okButton = dialogButton(
          "OK",
          icon: Icon(Icons.done_rounded),
          onPressed: canSubmit ? submit : null,
        );
        if (!isDesktop && !isWebDesktop && localPasswordSet) {
          return [
            Align(
              alignment: Alignment.centerRight,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    cancelButton,
                    const SizedBox(width: 4),
                    removeButton,
                    const SizedBox(width: 4),
                    okButton,
                  ],
                ),
              ),
            ),
          ];
        }
        return [
          cancelButton,
          if (localPasswordSet) removeButton,
          okButton,
        ];
      })(),
      onSubmit: canSubmit ? submit : null,
      onCancel: close,
    );
  });
}

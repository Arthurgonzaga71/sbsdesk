import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/consts.dart';
import 'package:flutter_hbb/desktop/pages/desktop_home_page.dart';
import 'package:flutter_hbb/desktop/pages/desktop_setting_page.dart';
import 'package:flutter_hbb/desktop/widgets/tabbar_widget.dart';
import 'package:flutter_hbb/desktop/widgets/sbs_design_system.dart';
import 'package:flutter_hbb/models/platform_model.dart';
import 'package:flutter_hbb/models/state_model.dart';
import 'package:get/get.dart';
import 'package:window_manager/window_manager.dart';
// import 'package:flutter/services.dart';

import '../../common/shared_state.dart';

class DesktopTabPage extends StatefulWidget {
  const DesktopTabPage({Key? key}) : super(key: key);

  @override
  State<DesktopTabPage> createState() => _DesktopTabPageState();

  static void onAddSetting(
      {SettingsTabKey initialPage = SettingsTabKey.general}) {
    try {
      DesktopTabController tabController = Get.find<DesktopTabController>();
      tabController.add(TabInfo(
          key: kTabLabelSettingPage,
          label: kTabLabelSettingPage,
          selectedIcon: Icons.build_sharp,
          unselectedIcon: Icons.build_outlined,
          page: DesktopSettingPage(
            key: const ValueKey(kTabLabelSettingPage),
            initialTabkey: initialPage,
          )));
    } catch (e) {
      debugPrintStack(label: '$e');
    }
  }
}

class _DesktopTabPageState extends State<DesktopTabPage> {
  final tabController = DesktopTabController(tabType: DesktopTabType.main);
  _DesktopTabPageState() {
    RemoteCountState.init();
    Get.put<DesktopTabController>(tabController);
    tabController.add(TabInfo(
        key: kTabLabelHomePage,
        label: kTabLabelHomePage,
        selectedIcon: Icons.home_sharp,
        unselectedIcon: Icons.home_outlined,
        closable: false,
        page: DesktopHomePage(
          key: const ValueKey(kTabLabelHomePage),
        )));
    if (bind.isIncomingOnly()) {
      tabController.onSelected = (key) {
        if (key == kTabLabelHomePage) {
          windowManager.setSize(getIncomingOnlyHomeSize());
          setResizable(false);
        } else {
          windowManager.setSize(getIncomingOnlySettingsSize());
          setResizable(true);
        }
      };
    }
  }

  @override
  void initState() {
    super.initState();
    // HardwareKeyboard.instance.addHandler(_handleKeyEvent);
  }

  /*
  bool _handleKeyEvent(KeyEvent event) {
    if (!mouseIn && event is KeyDownEvent) {
      print('key down: ${event.logicalKey}');
      shouldBeBlocked(_block, canBeBlocked);
    }
    return false; // allow it to propagate
  }
  */

  @override
  void dispose() {
    // HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    Get.delete<DesktopTabController>();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIncomingOnly = bind.isIncomingOnly();
    final tabPage = DesktopTab(
      controller: tabController,
      showTabBar: true,
      showLogo: bind.mainGetAppNameSync() != 'SBS Desk',
      showMinimize: bind.mainGetAppNameSync() != 'SBS Desk',
      showMaximize: bind.mainGetAppNameSync() != 'SBS Desk',
      showClose: bind.mainGetAppNameSync() != 'SBS Desk',
      tail: Offstage(
        offstage: isIncomingOnly ||
            bind.isDisableSettings() ||
            bind.mainGetAppNameSync() == 'SBS Desk',
        child: ActionIcon(
          message: 'Settings',
          icon: IconFont.menu,
          onTap: DesktopTabPage.onAddSetting,
          isClose: false,
        ),
      ),
    );
    final isSbsDesk = bind.mainGetAppNameSync() == 'SBS Desk';
    final themedTabPage = isSbsDesk
        ? Theme(
            data: Theme.of(context).copyWith(
              extensions: const [
                TabbarTheme(
                  selectedTabIconColor: SbsPalette.primary,
                  unSelectedTabIconColor: SbsPalette.secondaryText,
                  selectedTextColor: SbsPalette.text,
                  unSelectedTextColor: SbsPalette.secondaryText,
                  selectedIconColor: SbsPalette.primary,
                  unSelectedIconColor: SbsPalette.secondaryText,
                  dividerColor: SbsPalette.outline,
                  hoverColor: SbsPalette.outline,
                  closeHoverColor: SbsPalette.outline,
                  selectedTabBackgroundColor: SbsPalette.background,
                ),
              ],
            ),
            child: tabPage,
          )
        : tabPage;
    final tabWidget = Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: isIncomingOnly
          ? themedTabPage
          : Column(
              children: [
                _buildSbsTitleBar(context),
                Expanded(child: themedTabPage),
              ],
            ),
    );
    return isMacOS || kUseCompatibleUiMode
        ? tabWidget
        : Obx(
            () => DragToResizeArea(
              resizeEdgeSize: stateGlobal.resizeEdgeSize.value,
              enableResizeEdges: bind.mainGetAppNameSync() == 'SBS Desk'
                  ? const <ResizeEdge>[]
                  : windowManagerEnableResizeEdges,
              child: tabWidget,
            ),
          );
  }

  Widget _buildSbsTitleBar(BuildContext context) {
    return DragToMoveArea(
      child: MouseRegion(
        cursor: SystemMouseCursors.move,
        child: Container(
          height: 46,
          color: SbsPalette.background,
          child: Row(
            children: [
              const Expanded(child: SizedBox.expand()),
              IconButton(
                tooltip: 'Minimizar',
                visualDensity: VisualDensity.compact,
                onPressed: () => windowManager.minimize(),
                icon: const Icon(Icons.minimize_rounded, size: 17),
              ),
              IconButton(
                tooltip: 'Fechar SBS Desk',
                visualDensity: VisualDensity.compact,
                onPressed: () => windowManager.close(),
                icon: const Icon(Icons.close_rounded, size: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

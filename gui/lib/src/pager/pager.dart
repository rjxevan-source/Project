import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'dart:math' as math;

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart' show MaterialPage;
import 'package:get/get.dart';
import 'package:reboot_common/common.dart';
import 'package:reboot_launcher/src/controller/backend_controller.dart';
import 'package:reboot_launcher/src/controller/dll_controller.dart';
import 'package:reboot_launcher/src/controller/game_controller.dart';
import 'package:reboot_launcher/src/controller/hosting_controller.dart';
import 'package:reboot_launcher/src/controller/server_browser_controller.dart';
import 'package:reboot_launcher/src/controller/settings_controller.dart';
import 'package:reboot_launcher/src/pager/page_suggestion.dart';
import 'package:reboot_launcher/src/util/matchmaker.dart';
import 'package:reboot_launcher/src/util/os.dart';
import 'package:reboot_launcher/src/util/translations.dart';
import 'package:reboot_launcher/src/tile/profile_tile.dart';
import 'package:reboot_launcher/src/messenger/dialog.dart';
import 'package:reboot_launcher/src/messenger/info_bar.dart';
import 'package:reboot_launcher/src/messenger/overlay.dart';
import 'package:reboot_launcher/src/pager/abstract_page.dart';
import 'package:reboot_launcher/src/page/pages.dart';
import 'package:reboot_launcher/src/util/updater.dart';
import 'package:reboot_launcher/src/messenger/info_bar_area.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:window_manager/window_manager.dart';

final GlobalKey<OverlayTargetState> profileOverlayKey = GlobalKey();
const double _kDefaultPadding = 12.0;

class RebootPager extends StatefulWidget {

  const RebootPager({Key? key}) : super(key: key);

  @override
  State<RebootPager> createState() => _RebootPagerState();
}

class _RebootPagerState extends State<RebootPager> with WindowListener, AutomaticKeepAliveClientMixin {
  final BackendController _backendController = Get.find<BackendController>();
  final GameController _gameController = Get.find<GameController>();
  final HostingController _hostingController = Get.find<HostingController>();
  final ServerBrowserController _serverBrowserController = Get.find<ServerBrowserController>();
  final SettingsController _settingsController = Get.find<SettingsController>();
  final DllController _dllController = Get.find<DllController>();
  final GlobalKey _searchKey = GlobalKey();
  final FocusNode _searchFocusNode = FocusNode();
  final TextEditingController _searchController = TextEditingController();
  final RxBool _focused = RxBool(true);
  final PageController _pageController = PageController(keepPage: true, initialPage: pageIndex.value);

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _syncPageViewWithNavigator();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkUpdates();
      _checkGameServer();
    });
  }

  void _syncPageViewWithNavigator() {
    var lastPage = pageIndex.value;
    pageIndex.listen((index) {
      if(index == lastPage) {
        return;
      }

      lastPage = index;
      _pageController.jumpToPage(index);
      pagesController.add(null);
    });
  }

  Future<void> _checkGameServer() async {
    try {
      final address = _backendController.gameServerAddress.text;
      if(isLocalHost(address)) {
        return;
      }

      final result = await pingGameServer(address);
      if(result) {
        return;
      }

      _backendController.gameServerAddress.text = kDefaultGameServerHost;
      WidgetsBinding.instance.addPostFrameCallback((_) => showRebootInfoBar(
          translations.serverNoLongerAvailableUnnamed,
          severity: InfoBarSeverity.warning,
          duration: infoBarLongDuration
      ));
    }catch(_) {
      // Intended behaviour
      // Just ignore the error
    }
  }

  void _checkUpdates() {
    checkLauncherUpdate(
      onUpdate: (latestVersion) {
        late InfoBarEntry infoBar;
        infoBar = showRebootInfoBar(
            translations.updateAvailable(latestVersion.toString()),
            duration: null,
            severity: InfoBarSeverity.warning,
            action: Button(
              child: Text(translations.updateAvailableAction),
              onPressed: () {
                infoBar.close();
                launchUrl(Uri.parse("https://github.com/rjxevan-source/Project/releases"));
              },
            )
        );
      }
    );

    if(!dllsDirectory.existsSync()) {
      dllsDirectory.createSync(recursive: true);
    }

    _dllController.downloadAndGuardDependencies();
  }

  @override
  void onWindowClose() async {
    try {
      await windowManager.hide();
    }catch(error) {
      log("[WINDOW] Cannot hide window: $error");
    }

    try {
      await _serverBrowserController.removeServer(_hostingController.uuid);
    }catch(error) {
      log("[HOSTING] Cannot discard server on exit: $error");
    }

    try {
      await _backendController.stop();
    }catch(error) {
      log("[BACKEND] Cannot stop backend on exit: $error");
    }

    try {
      _gameController.instance.value?.kill();
    }catch(error) {
      log("[GAME] Cannot stop game on exit: $error");
    }

    try {
      _hostingController.instance.value?.kill();
    }catch(error) {
      log("[HOST] Cannot stop host on exit: $error");
    }

    try {
      await stopDownloadServer();
    }catch(error) {
      log("[ARIA] Cannot stop aria server on exit: $error");
    }

    exit(0);
  }

  @override
  void dispose() {
    _searchFocusNode.dispose();
    _searchController.dispose();
    pagesController.close();
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  void onWindowFocus() {
    _focused.value = true;
  }

  @override
  void onWindowBlur() {
    _focused.value = !_focused.value;
  }

  @override
  void onWindowDocked() {
    _focused.value = true;
  }

  @override
  void onWindowMaximize() {
    _focused.value = true;
  }

  @override
  void onWindowMinimize() {
    _focused.value = false;
  }

  @override
  void onWindowResize() {
    _focused.value = true;
  }

  @override
  void onWindowMove() {
    _focused.value = true;
  }

  @override
  void onWindowRestore() {
    _focused.value = true;
  }

  @override
  void onWindowUndocked() {
    _focused.value = true;
  }

  @override
  void onWindowUnmaximize() {
    _focused.value = true;
  }

  @override
  void onWindowResized() {
    _focused.value = true;
    windowManager.getSize().then((size) {
      _settingsController.saveWindowSize(size);
    });
  }

  @override
  void onWindowMoved() {
    _focused.value = true;
    windowManager.getPosition().then((position) {
      _settingsController.saveWindowOffset(position);
    });
  }

  @override
  void onWindowEnterFullScreen() {
    _focused.value = true;
  }

  @override
  void onWindowLeaveFullScreen() {
    _focused.value = true;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    _settingsController.language.value;
    loadTranslations(context);
    return Container(
        color: FluentTheme.of(context).micaBackgroundColor.withOpacity(0.93),
        child: Navigator(
          key: appNavigatorKey,
          onPopPage: (page, data) => false,
          pages: [
            MaterialPage(
              child: Overlay(
                key: appOverlayKey,
                initialEntries: [
                  OverlayEntry(
                      maintainState: true,
                      builder: (context) => Row(
                        children: [
                          _buildLateralView(),
                          _buildBody()
                        ],
                      )
                  )
                ],
              ),
            )
          ],
        )
    );
  }

  Widget _buildBody() => Expanded(
    child: Padding(
        padding: EdgeInsets.only(
            left: _kDefaultPadding,
            right: _kDefaultPadding * 2,
            top: _kDefaultPadding,
            bottom: _kDefaultPadding * 2
        ),
        child: Column(
          children: [
            Expanded(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                    maxWidth: 1000
                ),
                child: Center(
                  child: Column(
                    children: [
                      _buildBodyHeader(),
                      const SizedBox(height: 24.0),
                      Expanded(
                          child: Stack(
                            fit: StackFit.loose,
                            children: [
                              Positioned.fill(
                                child: CustomPaint(
                                  painter: _GalaxyBackgroundPainter(),
                                ),
                              ),
                              Positioned.fill(
                                child: IgnorePointer(
                                  child: Center(
                                    child: Opacity(
                                      opacity: 0.12,
                                      child: Text(
                                        "∞",
                                        style: TextStyle(
                                          fontSize: 300.0,
                                          height: 1.0,
                                          fontWeight: FontWeight.w300,
                                          color: Color(0xFFB794F6),
                                          shadows: [
                                            Shadow(
                                              color: Color(0xFF8B5CF6),
                                              blurRadius: 42.0,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              _buildBodyContent(),
                              InfoBarArea(
                                  key: infoBarAreaKey
                              )
                            ],
                          )
                      ),
                    ],
                  ),
                ),
              ),
            )
          ],
        )
    ),
  );

  Widget _buildBodyContent() => PageView.builder(
      physics: const NeverScrollableScrollPhysics(),
      controller: _pageController,
      itemBuilder: (context, index) => Navigator(
        onPopPage: (page, data) => true,
        observers: [
          _NestedPageObserver(
              onChanged: (routeName) {
                if(routeName != null) {
                  pageIndex.refresh();
                  addSubPageToCurrent(routeName);
                }
              }
          )
        ],
        pages: [
          MaterialPage(
              child: KeyedSubtree(
                  key: getPageKeyByIndex(index),
                  child: pages[index]
              )
          )
        ],
      ),
      itemCount: pages.length
  );

  Widget _buildBodyHeader() {
    final themeMode = _settingsController.themeMode.value;
    final inactiveColor = themeMode == ThemeMode.dark
        || (themeMode == ThemeMode.system && isDarkMode) ? Colors.grey[60] : Colors.grey[100];
    return Align(
      alignment: Alignment.centerLeft,
      child: StreamBuilder(
          stream: pagesController.stream,
          builder: (context, _) {
            final elements = <TextSpan>[];
            final subPagesLength = currentPageStack.length;
            final pagesLength = subPagesLength + 1;
            elements.add(_buildBodyHeaderNestedPage(
                name: currentPage.name,
                index: 0,
                length: pagesLength,
                inactiveColor: inactiveColor
            ));
            for(var index = 0; index < subPagesLength; index++) {
              elements.add(_buildBodyHeaderPageSeparator(inactiveColor));
              elements.add(_buildBodyHeaderNestedPage(
                  name: currentPageStack.elementAt(index),
                  index: index + 1,
                  length: pagesLength,
                  inactiveColor: inactiveColor
              ));
            }

            return Text.rich(
              TextSpan(
                  children: elements
              ),
              style: TextStyle(
                  fontSize: 32.0,
                  fontWeight: FontWeight.w600
              ),
            );
          }
      ),
    );
  }

  TextSpan _buildBodyHeaderPageSeparator(Color inactiveColor) => TextSpan(
      text: " > ",
      style: TextStyle(
          color: inactiveColor
      )
  );

  TextSpan _buildBodyHeaderNestedPage({
    required String name,
    required int index,
    required int length,
    required Color inactiveColor
  }) {
    final last = index == length - 1;
    return TextSpan(
      text: name,
      recognizer: last ? null : (TapGestureRecognizer()..onTap = () {
        if(inDialog) {
          return;
        }

        var pops = length - 1 - index;
        while(pops-- > 0) {
          Navigator.of(pageKey.currentContext!).pop();
          final element = currentPageStack.removeLast();
          appStack.remove(element);
        }
        pagesController.add(null);
      }),
      style: TextStyle(
          color: last ? null : inactiveColor
      )
  );
  }

  Widget _buildLateralView() => SizedBox(
    width: 270,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20.0, 18.0, 16.0, 10.0),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFF8B5CF6).withOpacity(0.18),
                  borderRadius: BorderRadius.circular(12.0),
                ),
                child: const Text(
                  "∞",
                  style: TextStyle(
                    color: Color(0xFFB794F6),
                    fontSize: 34.0,
                    height: 1.0,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              const Expanded(
                child: Text(
                  "PROJECT ONINOSHIMA",
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 14.0,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        Obx(() {
          pageIndex.value;
          return ProfileWidget(
              overlayKey: profileOverlayKey
          );
        }),
        _autoSuggestBox,
        const SizedBox(height: 12.0),
        _buildNavigationTrail()
      ],
    ),
  );

  Widget _buildNavigationTrail() => Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(
            horizontal: 16.0
        ),
        child: Scrollbar(
          child: ListView.separated(
            primary: true,
            itemCount: pages.length,
            separatorBuilder: (context, index) => const SizedBox(
                height: 4.0
            ),
            itemBuilder: (context, index) => _buildNavigationItem(pages[index]),
          ),
        ),
      )
  );

  Widget _buildNavigationItem(AbstractPage page) {
    final index = page.type.index;
    return OverlayTarget(
      key: getOverlayTargetKeyByPage(index),
      child: HoverButton(
        onPressed: () {
          final lastPageIndex = pageIndex.value;
          if(lastPageIndex != index) {
            pageIndex.value = index;
          }else if(currentPageStack.isNotEmpty) {
            Navigator.of(pageKey.currentContext!).pop();
            final element = currentPageStack.removeLast();
            appStack.remove(element);
            pagesController.add(null);
          }
        },
        builder: (context, states) => Obx(() => Container(
          height: 36,
          decoration: BoxDecoration(
              color: pageIndex.value == index
                  ? const Color(0xFF59329A).withOpacity(0.38)
                  : ButtonThemeData.uncheckedInputColor(
                      FluentTheme.of(context),
                      states,
                      transparentWhenNone: true,
                    ),
              borderRadius: BorderRadius.all(Radius.circular(6.0))
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: 8.0
            ),
            child: Row(
              children: [
                SizedBox.square(
                    dimension: 24,
                    child: Image.asset(page.iconAsset)
                ),
                const SizedBox(width: 12.0),
                Text(page.name)
              ],
            ),
          ),
        )),
      ),
    );
  }

  Widget get _autoSuggestBox => Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: 16.0,
          vertical: 8.0
      ),
      child: AutoSuggestBox<PageSuggestion>(
        key: _searchKey,
        controller: _searchController,
        placeholder: translations.find,
        focusNode: _searchFocusNode,
        selectionHeightStyle: BoxHeightStyle.max,
        itemBuilder: (context, item) => ListTile(
            onPressed: () {
              pageIndex.value = item.value.pageIndex;
              _searchController.clear();
              _searchFocusNode.unfocus();
            },
            leading: item.child,
            title: Text(
                item.value.name,
                overflow: TextOverflow.clip,
                maxLines: 1
            )
        ),
        items: _suggestedItems,
        autofocus: true,
        trailingIcon: IgnorePointer(
            child: IconButton(
              onPressed: () {},
              icon: Transform.flip(
                  flipX: true,
                  child: const Icon(FluentIcons.search)
              ),
            )
        ),
      )
  );

  List<AutoSuggestBoxItem<PageSuggestion>> get _suggestedItems => pages.mapMany((page) {
    final pageIcon = SizedBox.square(
        dimension: 24,
        child: Image.asset(page.iconAsset)
    );
    final results = <AutoSuggestBoxItem<PageSuggestion>>[];
    results.add(AutoSuggestBoxItem(
        value: PageSuggestion(
            name: page.name,
            description: "",
            pageIndex: page.index
        ),
        label: page.name,
        child: pageIcon
    ));
    return results;
  }).toList();
}

class _NestedPageObserver extends NavigatorObserver {
  final void Function(String?) onChanged;

  _NestedPageObserver({required this.onChanged});

  @override
  void didPush(Route route, Route? previousRoute) {
    if(previousRoute != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onChanged(route.settings.name));
    }
  }
}

class _GalaxyBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF080616),
            Color(0xFF100B27),
            Color(0xFF080A19),
          ],
        ).createShader(bounds),
    );

    void nebula(Offset center, double radius, Color color) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withOpacity(0.22), color.withOpacity(0.07), color.withOpacity(0.0)],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: radius));
      canvas.drawCircle(center, radius, paint);
    }

    nebula(Offset(size.width * 0.22, size.height * 0.28), size.width * 0.42, const Color(0xFF7137C8));
    nebula(Offset(size.width * 0.78, size.height * 0.72), size.width * 0.48, const Color(0xFF3154A8));
    nebula(Offset(size.width * 0.56, size.height * 0.18), size.width * 0.25, const Color(0xFF9A45C8));

    final starPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 150; i++) {
      final xSeed = (i * 73 + 19) % 997 / 997.0;
      final ySeed = (i * 151 + 47) % 991 / 991.0;
      final radius = 0.45 + ((i * 13) % 10) / 10.0;
      final alpha = 0.28 + ((i * 17) % 65) / 100.0;
      starPaint.color = Colors.white.withOpacity(alpha);
      canvas.drawCircle(Offset(xSeed * size.width, ySeed * size.height), radius, starPaint);
    }

    final glowPaint = Paint()
      ..color = const Color(0xFFB794F6).withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    for (var i = 0; i < 18; i++) {
      final x = ((i * 211 + 83) % 997) / 997.0 * size.width;
      final y = ((i * 97 + 31) % 991) / 991.0 * size.height;
      canvas.drawCircle(Offset(x, y), 1.5, glowPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GalaxyBackgroundPainter oldDelegate) => false;
}

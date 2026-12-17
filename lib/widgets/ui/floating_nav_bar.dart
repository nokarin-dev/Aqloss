import 'package:aqloss/l10n/l10n.dart';
import 'package:aqloss/theme/aqloss_tokens.dart';
import 'package:aqloss/widgets/shared/m3_playback_progress.dart';
import 'package:material_ui/material_ui.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

class FloatingNavBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  const FloatingNavBar({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
  });

  static const _destinations = [
    (
      Icons.play_circle_outline_rounded,
      Icons.play_circle_rounded,
      'sidebar.now_playing',
    ),
    (
      Icons.library_music_outlined,
      Icons.library_music_rounded,
      'sidebar.library',
    ),
    (Icons.album_outlined, Icons.album_rounded, 'sidebar.albums'),
    (Icons.settings_outlined, Icons.settings_rounded, 'sidebar.settings'),
    (Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'sidebar.more'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final isM3 = context.isMaterial3Ui;
    final cs = Theme.of(context).colorScheme;
    final aq = context.aq;

    if (isM3) {
      return Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, 8 + bottom),
        child: m3eScope(
          context,
          M3ENavigationBar(
            destinations: [
              for (final d in _destinations)
                M3ENavigationBarDestination(
                  icon: Icon(d.$1),
                  selectedIcon: Icon(d.$2),
                  label: tr(d.$3),
                ),
            ],
            selectedIndex: selectedIndex,
            onDestinationSelected: onSelected,
            labelBehavior: M3ENavBarLabelBehavior.alwaysHide,
            size: M3ENavBarSize.small,
            density: M3ENavBarDensity.compact,
            shapeFamily: M3ENavBarShapeFamily.round,
            indicatorStyle: M3ENavBarIndicatorStyle.pill,
            backgroundColor: cs.surfaceContainerHigh,
            elevation: 3,
            safeArea: false,
          ),
        ),
      );
    }

    final bg = aq.surfaceVariant;
    final shadow = Colors.black.withValues(alpha: 0.35);
    final indicator = aq.onSurface.withValues(alpha: 0.10);
    final selected = aq.onSurface;
    final unselected = aq.onSurface.withValues(alpha: 0.32);

    return Padding(
      padding: EdgeInsets.fromLTRB(14, 0, 14, 10 + bottom),
      child: Material(
        elevation: 6,
        shadowColor: shadow,
        color: bg,
        surfaceTintColor: Colors.transparent,
        borderRadius: BorderRadius.circular(22),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: MediaQuery(
            data: MediaQuery.of(context).removePadding(removeBottom: true),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                backgroundColor: Colors.transparent,
                elevation: 0,
                height: 58,
                indicatorColor: indicator,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                iconTheme: WidgetStateProperty.resolveWith((states) {
                  return IconThemeData(
                    size: 22,
                    color: states.contains(WidgetState.selected)
                        ? selected
                        : unselected,
                  );
                }),
              ),
              child: NavigationBar(
                selectedIndex: selectedIndex,
                onDestinationSelected: onSelected,
                destinations: [
                  for (final d in _destinations)
                    NavigationDestination(
                      icon: Icon(d.$1),
                      selectedIcon: Icon(d.$2),
                      label: tr(d.$3),
                      tooltip: tr(d.$3),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

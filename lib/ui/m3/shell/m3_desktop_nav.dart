import 'package:aqloss/l10n/l10n.dart';
import 'package:aqloss/models/playlist.dart';
import 'package:aqloss/models/track.dart';
import 'package:aqloss/providers/library_provider.dart';
import 'package:aqloss/providers/player_provider.dart';
import 'package:aqloss/providers/playlist_provider.dart';
import 'package:aqloss/services/playlist_io_service.dart';
import 'package:aqloss/ui/m3/m3_route.dart';
import 'package:aqloss/widgets/playlist/playlist_art_icon.dart';
import 'package:aqloss/widgets/q_toast.dart';
import 'package:aqloss/widgets/queue_panel.dart';
import 'package:aqloss/widgets/shared/input_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_3_expressive/material_3_expressive.dart';

class M3DesktopNav extends ConsumerStatefulWidget {
  final int route;
  final bool collapsed;
  final ValueChanged<int> onSelect;
  final VoidCallback onToggleCollapse;

  const M3DesktopNav({
    super.key,
    required this.route,
    required this.collapsed,
    required this.onSelect,
    required this.onToggleCollapse,
  });

  @override
  ConsumerState<M3DesktopNav> createState() => _M3DesktopNavState();
}

class _M3DesktopNavState extends ConsumerState<M3DesktopNav>
    with SingleTickerProviderStateMixin {
  static const _collapsedWidth = 56.0;
  static const _expandedWidth = 212.0;

  late final AnimationController _widthCtrl;
  late final Animation<double> _widthAnim;

  @override
  void initState() {
    super.initState();
    _widthCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      value: widget.collapsed ? 0 : 1,
    );
    _widthAnim = CurvedAnimation(
      parent: _widthCtrl,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void didUpdateWidget(M3DesktopNav old) {
    super.didUpdateWidget(old);
    if (widget.collapsed != old.collapsed) {
      widget.collapsed ? _widthCtrl.reverse() : _widthCtrl.forward();
    }
  }

  @override
  void dispose() {
    _widthCtrl.dispose();
    super.dispose();
  }

  Future<void> _createPlaylist() async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => InputDialog(
        title: tr('playlists.new'),
        hint: tr('playlists.name'),
        confirmLabel: tr('playlists.create'),
        controller: ctrl,
      ),
    );
    if (name != null && name.isNotEmpty) {
      ref.read(playlistProvider.notifier).create(name);
    }
  }

  Future<void> _importPlaylist() async {
    final result = await PlaylistIOService.import();
    if (!mounted) return;
    if (result.success && result.playlist != null) {
      await ref
          .read(playlistProvider.notifier)
          .importPlaylist(result.playlist!);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              trFill("playlists.imported", {'name': result.playlist!.name}),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } else if (result.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            trFill('playlists.import_failed', {'error': '${result.error}'}),
          ),
        ),
      );
    }
  }

  Future<void> _renamePlaylist(Playlist pl) async {
    final ctrl = TextEditingController(text: pl.name);
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => InputDialog(
        title: tr('playlists.rename'),
        hint: pl.name,
        confirmLabel: tr('eq.save'),
        controller: ctrl,
      ),
    );
    if (name != null && name.isNotEmpty) {
      ref.read(playlistProvider.notifier).rename(pl.id, name);
    }
  }

  void _onDropToPlaylist(Playlist pl, List<Track> tracks) {
    ref.read(playlistProvider.notifier).addTracks(pl.id, tracks);
    QToast.show(
      context,
      tracks.length == 1
          ? trFill('queue.added_playlist', {'name': pl.name})
          : trFill('queue.added_playlist_count', {
              'count': '${tracks.length}',
              'name': pl.name,
            }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final playlists = ref.watch(playlistProvider);
    final library = ref.watch(libraryProvider);
    final player = ref.watch(playerProvider);
    final collapsed = widget.collapsed;
    final queueLen = player.queue.length;

    return AnimatedBuilder(
      animation: _widthAnim,
      builder: (context, child) {
        final w =
            _collapsedWidth +
            (_expandedWidth - _collapsedWidth) * _widthAnim.value;
        return SizedBox(width: w, child: child);
      },
      child: Material(
        color: cs.surfaceContainerLow,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.4),
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _CollapseHeader(
                collapsed: collapsed,
                trackCount: library.totalTracks,
                onToggle: widget.onToggleCollapse,
              ),
              const SizedBox(height: 4),
              _NavDest(
                icon: Icons.play_circle_outline_rounded,
                selectedIcon: Icons.play_circle_rounded,
                label: M3Route.titleFor(M3Route.player),
                selected: widget.route == M3Route.player,
                collapsed: collapsed,
                trailing: player.currentTrack != null
                    ? _PlayingDot(
                        playing: player.status == PlayerStatus.playing,
                      )
                    : null,
                onTap: () => widget.onSelect(M3Route.player),
              ),
              _NavDest(
                icon: Icons.library_music_outlined,
                selectedIcon: Icons.library_music_rounded,
                label: M3Route.titleFor(M3Route.library),
                selected: widget.route == M3Route.library,
                collapsed: collapsed,
                onTap: () => widget.onSelect(M3Route.library),
              ),
              _NavDest(
                icon: Icons.album_outlined,
                selectedIcon: Icons.album_rounded,
                label: M3Route.titleFor(M3Route.albums),
                selected: widget.route == M3Route.albums,
                collapsed: collapsed,
                onTap: () => widget.onSelect(M3Route.albums),
              ),
              _NavDest(
                icon: Icons.person_outline_rounded,
                selectedIcon: Icons.person_rounded,
                label: M3Route.titleFor(M3Route.artists),
                selected: widget.route == M3Route.artists,
                collapsed: collapsed,
                onTap: () => widget.onSelect(M3Route.artists),
              ),
              _NavDest(
                icon: Icons.history_rounded,
                selectedIcon: Icons.history_rounded,
                label: M3Route.titleFor(M3Route.history),
                selected: widget.route == M3Route.history,
                collapsed: collapsed,
                onTap: () => widget.onSelect(M3Route.history),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  collapsed ? 8 : 16,
                  12,
                  collapsed ? 8 : 8,
                  6,
                ),
                child: collapsed
                    ? Tooltip(
                        message: tr('playlists.new'),
                        child: IconButton.filledTonal(
                          icon: const Icon(Icons.add_rounded, size: 18),
                          visualDensity: VisualDensity.compact,
                          onPressed: _createPlaylist,
                        ),
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: Text(
                              tr('sidebar.playlists'),
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                letterSpacing: 0.8,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.upload_file_rounded,
                              size: 18,
                            ),
                            tooltip: tr('playlists.import'),
                            visualDensity: VisualDensity.compact,
                            onPressed: _importPlaylist,
                          ),
                          IconButton.filledTonal(
                            icon: const Icon(Icons.add_rounded, size: 18),
                            tooltip: tr('playlists.new'),
                            visualDensity: VisualDensity.compact,
                            onPressed: _createPlaylist,
                          ),
                        ],
                      ),
              ),
              Expanded(
                child: playlists.isEmpty
                    ? collapsed
                          ? const SizedBox.shrink()
                          : Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                ),
                                child: Text(
                                  tr('playlists.empty'),
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            )
                    : ListView.builder(
                        padding: EdgeInsets.symmetric(
                          horizontal: collapsed ? 6 : 8,
                          vertical: 2,
                        ),
                        itemCount: playlists.length,
                        itemBuilder: (ctx, i) {
                          final pl = playlists[i];
                          final selected =
                              widget.route == M3Route.playlistBase + i;
                          return DragTarget<List<Track>>(
                            onAcceptWithDetails: (d) =>
                                _onDropToPlaylist(pl, d.data),
                            builder: (ctx, candidates, _) {
                              final highlight = candidates.isNotEmpty;
                              if (collapsed) {
                                return Tooltip(
                                  message: pl.name,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2,
                                    ),
                                    child: _PlaylistIconDest(
                                      playlist: pl,
                                      selected: selected,
                                      highlighted: highlight,
                                      onTap: () => widget.onSelect(
                                        M3Route.playlistBase + i,
                                      ),
                                    ),
                                  ),
                                );
                              }
                              return _PlaylistRow(
                                playlist: pl,
                                selected: selected,
                                highlighted: highlight,
                                onTap: () =>
                                    widget.onSelect(M3Route.playlistBase + i),
                                onPlay: pl.tracks.isNotEmpty
                                    ? () => ref
                                          .read(playerProvider.notifier)
                                          .loadWithQueue(
                                            pl.tracks.first,
                                            pl.tracks,
                                          )
                                    : null,
                                onRename: () => _renamePlaylist(pl),
                                onDelete: () => ref
                                    .read(playlistProvider.notifier)
                                    .delete(pl.id),
                              );
                            },
                          );
                        },
                      ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              const SizedBox(height: 4),
              _NavDest(
                icon: Icons.settings_outlined,
                selectedIcon: Icons.settings_rounded,
                label: M3Route.titleFor(M3Route.settings),
                selected: widget.route == M3Route.settings,
                collapsed: collapsed,
                onTap: () => widget.onSelect(M3Route.settings),
              ),
              _NavDest(
                icon: Icons.queue_music_outlined,
                selectedIcon: Icons.queue_music_rounded,
                label: tr('sidebar.queue'),
                selected: ref.watch(queuePanelOpenProvider),
                collapsed: collapsed,
                trailing: queueLen > 0
                    ? _QueueBadge(count: queueLen, collapsed: collapsed)
                    : null,
                onTap: () {
                  final n = ref.read(queuePanelOpenProvider.notifier);
                  n.state = !n.state;
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _CollapseHeader extends StatelessWidget {
  final bool collapsed;
  final int trackCount;
  final VoidCallback onToggle;

  const _CollapseHeader({
    required this.collapsed,
    required this.trackCount,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
      child: M3ETappable(
        onTap: onToggle,
        pressedScale: 0.97,
        haptic: M3EHapticFeedback.light,
        semanticLabel: collapsed
            ? tr('sidebar.expand')
            : tr('sidebar.collapse'),
        builder: (context, state) {
          final hovered = state.hovered;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: collapsed ? 0 : 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: hovered
                  ? cs.onSurface.withValues(alpha: 0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Tooltip(
              message: collapsed
                  ? tr('sidebar.expand')
                  : tr('sidebar.collapse'),
              preferBelow: false,
              child: collapsed
                  ? Center(
                      child: Icon(
                        Icons.menu_open_rounded,
                        size: 22,
                        color: cs.onSurfaceVariant,
                      ),
                    )
                  : Row(
                      children: [
                        Icon(
                          Icons.menu_rounded,
                          size: 22,
                          color: cs.onSurfaceVariant,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aqloss',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.2,
                                ),
                              ),
                              if (trackCount > 0)
                                Text(
                                  trFill('library.tracks', {
                                    'count': '$trackCount',
                                  }),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_left_rounded,
                          size: 20,
                          color: cs.onSurfaceVariant,
                        ),
                      ],
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _NavDest extends StatelessWidget {
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final bool collapsed;
  final Widget? trailing;
  final VoidCallback onTap;

  const _NavDest({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.collapsed,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    final dest = M3ETappable(
      onTap: onTap,
      pressedScale: 0.97,
      haptic: M3EHapticFeedback.light,
      semanticLabel: label,
      builder: (context, state) {
        final hovered = state.hovered;
        final fill = selected
            ? cs.secondaryContainer
            : hovered
            ? cs.onSurface.withValues(alpha: 0.06)
            : Colors.transparent;
        final iconColor = selected
            ? cs.onSecondaryContainer
            : cs.onSurfaceVariant;
        final glyph = AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: Icon(
            selected ? selectedIcon : icon,
            key: ValueKey(selected),
            size: 22,
            color: iconColor,
          ),
        );

        if (collapsed) {
          return Stack(
            alignment: Alignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(selected ? 12 : 21),
                ),
                child: Center(child: glyph),
              ),
              if (trailing != null)
                Positioned(right: 0, top: 0, child: trailing!),
            ],
          );
        }

        return AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Row(
            children: [
              glyph,
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: selected ? cs.onSecondaryContainer : cs.onSurface,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ?trailing,
            ],
          ),
        );
      },
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: collapsed
          ? Tooltip(message: label, preferBelow: false, child: dest)
          : dest,
    );
  }
}

class _PlaylistRow extends StatefulWidget {
  final Playlist playlist;
  final bool selected;
  final bool highlighted;
  final VoidCallback onTap;
  final VoidCallback? onPlay;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  const _PlaylistRow({
    required this.playlist,
    required this.selected,
    required this.highlighted,
    required this.onTap,
    required this.onPlay,
    required this.onRename,
    required this.onDelete,
  });

  @override
  State<_PlaylistRow> createState() => _PlaylistRowState();
}

class _PlaylistRowState extends State<_PlaylistRow> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bg = widget.highlighted
        ? cs.primaryContainer.withValues(alpha: 0.45)
        : widget.selected
        ? cs.secondaryContainer
        : _hovered
        ? cs.onSurface.withValues(alpha: 0.06)
        : Colors.transparent;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onSecondaryTapDown: (d) => _showMenu(d.globalPosition),
          child: M3ETappable(
            onTap: widget.onTap,
            onLongPress: () {
              final box = context.findRenderObject() as RenderBox?;
              final pos = box?.localToGlobal(Offset.zero) ?? Offset.zero;
              _showMenu(pos + const Offset(120, 20));
            },
            pressedScale: 0.98,
            haptic: M3EHapticFeedback.light,
            builder: (context, state) {
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.fromLTRB(8, 6, 4, 6),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    PlaylistArtIcon(
                      playlist: widget.playlist,
                      size: 26,
                      radius: 6,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.playlist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontSize: 12.5,
                              fontWeight: widget.selected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                            ),
                          ),
                          Text(
                            trFill('library.tracks', {
                              'count': '${widget.playlist.length}',
                            }),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_hovered) ...[
                      if (widget.onPlay != null)
                        IconButton(
                          icon: const Icon(Icons.play_arrow_rounded, size: 18),
                          tooltip: tr('player.play'),
                          visualDensity: VisualDensity.compact,
                          constraints: const BoxConstraints(
                            minWidth: 28,
                            minHeight: 28,
                          ),
                          onPressed: widget.onPlay,
                        ),
                      IconButton(
                        icon: const Icon(Icons.more_vert_rounded, size: 16),
                        tooltip: tr('sidebar.more'),
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        onPressed: () {
                          final box = context.findRenderObject() as RenderBox?;
                          final pos =
                              box?.localToGlobal(Offset.zero) ?? Offset.zero;
                          _showMenu(pos + const Offset(120, 20));
                        },
                      ),
                    ] else
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          '${widget.playlist.length}',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showMenu(Offset pos) async {
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(pos.dx, pos.dy, pos.dx + 1, pos.dy + 1),
      items: [
        if (widget.onPlay != null)
          PopupMenuItem(value: 'play', child: Text(tr('player.play'))),
        PopupMenuItem(value: 'rename', child: Text(tr('playlists.rename'))),
        PopupMenuItem(value: 'delete', child: Text(tr('playlists.delete'))),
      ],
    );
    switch (action) {
      case 'play':
        widget.onPlay?.call();
      case 'rename':
        widget.onRename();
      case 'delete':
        widget.onDelete();
    }
  }
}

class _PlayingDot extends StatelessWidget {
  final bool playing;
  const _PlayingDot({required this.playing});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedScale(
      scale: playing ? 1 : 0.85,
      duration: const Duration(milliseconds: 240),
      child: Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: playing
              ? cs.primary
              : cs.onSurfaceVariant.withValues(alpha: 0.4),
        ),
      ),
    );
  }
}

class _QueueBadge extends StatelessWidget {
  final int count;
  final bool collapsed;
  const _QueueBadge({required this.count, required this.collapsed});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final label = count > 99 ? '99+' : '$count';
    return Badge(
      isLabelVisible: true,
      label: Text(label),
      backgroundColor: cs.primaryContainer,
      textColor: cs.onPrimaryContainer,
      smallSize: collapsed ? 16 : 18,
      padding: EdgeInsets.symmetric(horizontal: collapsed ? 4 : 5),
    );
  }
}

class _PlaylistIconDest extends StatelessWidget {
  final Playlist playlist;
  final bool selected;
  final bool highlighted;
  final VoidCallback onTap;

  const _PlaylistIconDest({
    required this.playlist,
    required this.selected,
    required this.highlighted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: highlighted
          ? cs.primaryContainer.withValues(alpha: 0.45)
          : selected
          ? cs.secondaryContainer
          : Colors.transparent,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(selected ? 12 : 16),
      ),
      child: InkWell(
        onTap: onTap,
        customBorder: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(selected ? 12 : 16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: PlaylistArtIcon(playlist: playlist, size: 24, radius: 6),
        ),
      ),
    );
  }
}

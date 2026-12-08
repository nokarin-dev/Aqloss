import 'package:aqloss/models/playlist.dart';
import 'package:aqloss/providers/settings_provider.dart';
import 'package:aqloss/theme/ui_framework.dart';
import 'package:aqloss/util/eq_presets.dart';
import 'package:aqloss/util/playback_speed.dart';

const kBackupFormat = 'aqloss-backup';
const kBackupVersion = 1;

class SettingsBackupPayload {
  final Map<String, dynamic> settings;
  final List<Playlist> playlists;
  final List<String> folders;

  const SettingsBackupPayload({
    required this.settings,
    required this.playlists,
    required this.folders,
  });
}

T? enumByName<T extends Enum>(List<T> values, Object? raw) {
  if (raw is! String || raw.isEmpty) return null;
  for (final v in values) {
    if (v.name == raw) return v;
  }
  return null;
}

String? _stringOrNull(Object? value) => value is String ? value : null;

bool _boolOr(Object? value, bool fallback) =>
    value is bool ? value : fallback;

num? _finiteNumberOrNull(Object? value) =>
    value is num && value.isFinite ? value : null;

double? _eqGainOrNull(Object? value) => _finiteNumberOrNull(value)
    ?.clamp(kEqGainMin, kEqGainMax)
    .toDouble();

int? _argbColorOrNull(Object? value) {
  final color = _finiteNumberOrNull(value);
  if (color == null || color < 0 || color > 0xFFFFFFFF) return null;
  return color.toInt();
}

Map<String, dynamic>? _stringKeyedMap(Object? value) {
  if (value is! Map) return null;
  final result = <String, dynamic>{};
  for (final entry in value.entries) {
    if (entry.key is! String) return null;
    result[entry.key as String] = entry.value;
  }
  return result;
}

Map<String, dynamic> settingsToJson(SettingsState s) => {
  'outputMode': s.outputMode.name,
  'selectedDeviceId': s.selectedDeviceId,
  'gaplessPlayback': s.gaplessPlayback,
  'crossfade': s.crossfade.name,
  'replayGainMode': s.replayGainMode.name,
  'replayGainPreamp': s.replayGainPreamp,
  'skipSilence': s.skipSilence,
  'playbackSpeed': s.playbackSpeed,
  'stopAfter': s.stopAfter.name,
  'eqEnabled': s.eqEnabled,
  'eqGains': s.eqGains,
  'eqUserPresets': [
    for (final p in s.eqUserPresets) {'name': p.name, 'gains': p.gains},
  ],
  'notchFilter': s.notchFilter,
  'themeMode': s.themeMode.name,
  'appStyle': s.appStyle.name,
  'uiFramework': s.uiFramework.name,
  'libraryViewMode': s.libraryViewMode.name,
  'albumViewMode': s.albumViewMode.name,
  'showBitDepthInLibrary': s.showBitDepthInLibrary,
  'showNowPlayingHeader': s.showNowPlayingHeader,
  'shortcuts': {for (final e in s.shortcuts.entries) e.key.name: e.value},
  'showAlbumArtBackground': s.showAlbumArtBackground,
  'spectrumEnabled': s.spectrumEnabled,
  'spectrumStyle': s.spectrumStyle,
  'scrobbleLastFm': s.scrobbleLastFm,
  'lastFmUsername': s.lastFmUsername,
  'lastFmApiKey': s.lastFmApiKey,
  'lastFmApiSecret': s.lastFmApiSecret,
  'lastFmSessionKey': s.lastFmSessionKey,
  'scrobbleListenBrainz': s.scrobbleListenBrainz,
  'listenBrainzToken': s.listenBrainzToken,
  'listenBrainzUsername': s.listenBrainzUsername,
  'accentMode': s.accentMode.name,
  'accentColor': s.accentColor,
  'stereoWidth': s.stereoWidth,
  'haasMs': s.haasMs,
  'discordRpc': s.discordRpc,
  'materialYou': s.materialYou,
  'hardwareAcceleration': s.hardwareAcceleration,
  'closeToTray': s.closeToTray,
  'reduceMotion': s.reduceMotion,
  'showTitleBar': s.showTitleBar,
  'language': s.language,
};

SettingsState settingsFromJson(
  Map<String, dynamic> json, {
  AudioOutputMode defaultOutputMode = AudioOutputMode.system,
}) {
  final shortcuts = <ShortcutAction, String>{};
  final rawShortcuts = json['shortcuts'];
  if (rawShortcuts is Map) {
    for (final e in rawShortcuts.entries) {
      final action = enumByName(ShortcutAction.values, e.key.toString());
      final value = e.value;
      if (action != null && value is String && value.isNotEmpty) {
        shortcuts[action] = value;
      }
    }
  }

  final presets = <EqPreset>[];
  final rawPresets = json['eqUserPresets'];
  if (rawPresets is List) {
    for (final item in rawPresets) {
      final preset = _stringKeyedMap(item);
      if (preset == null) continue;
      final rawName = preset['name'];
      if (rawName is! String) continue;
      final name = sanitizeEqPresetName(rawName);
      if (name == null || isBuiltInEqPresetName(name)) continue;
      final gainsRaw = preset['gains'];
      if (gainsRaw is! List) continue;
      final gains = <double>[
        for (final g in gainsRaw)
          if (_eqGainOrNull(g) case final value?) value,
      ];
      if (gains.isEmpty) continue;
      presets.add(EqPreset(name: name, gains: normalizeEqGains(gains)));
      if (presets.length >= kMaxEqUserPresets) break;
    }
  }

  final gainsRaw = json['eqGains'];
  final eqGains = <double>[
    if (gainsRaw is List)
      for (final g in gainsRaw)
        if (_eqGainOrNull(g) case final value?) value,
  ];

  return SettingsState(
    outputMode:
        enumByName(AudioOutputMode.values, json['outputMode']) ??
        defaultOutputMode,
    selectedDeviceId: _stringOrNull(json['selectedDeviceId']),
    gaplessPlayback: _boolOr(json['gaplessPlayback'], true),
    crossfade:
        enumByName(CrossfadeMode.values, json['crossfade']) ??
        CrossfadeMode.off,
    replayGainMode:
        enumByName(ReplayGainMode.values, json['replayGainMode']) ??
        ReplayGainMode.off,
    replayGainPreamp: (_finiteNumberOrNull(json['replayGainPreamp'])
                ?.toDouble() ??
            0)
        .clamp(-12, 12)
        .toDouble(),
    skipSilence: _boolOr(json['skipSilence'], false),
    playbackSpeed: clampPlaybackSpeed(
      _finiteNumberOrNull(json['playbackSpeed'])?.toDouble() ?? 1.0,
    ),
    stopAfter:
        enumByName(StopAfterMode.values, json['stopAfter']) ??
        StopAfterMode.off,
    eqEnabled: _boolOr(json['eqEnabled'], false),
    eqGains: normalizeEqGains(eqGains),
    eqUserPresets: presets,
    notchFilter: _boolOr(json['notchFilter'], true),
    themeMode:
        enumByName(ThemeMode.values, json['themeMode']) ?? ThemeMode.dark,
    appStyle: enumByName(AppStyle.values, json['appStyle']) ?? AppStyle.legacy,
    uiFramework:
        enumByName(UiFramework.values, json['uiFramework']) ??
        UiFramework.standalone,
    libraryViewMode:
        enumByName(LibraryViewMode.values, json['libraryViewMode']) ??
        LibraryViewMode.detail,
    albumViewMode:
        enumByName(LibraryViewMode.values, json['albumViewMode']) ??
        LibraryViewMode.detail,
    showBitDepthInLibrary: _boolOr(json['showBitDepthInLibrary'], true),
    showNowPlayingHeader: _boolOr(json['showNowPlayingHeader'], false),
    shortcuts: shortcuts,
    showAlbumArtBackground: _boolOr(json['showAlbumArtBackground'], true),
    spectrumEnabled: _boolOr(json['spectrumEnabled'], true),
    spectrumStyle:
        (_finiteNumberOrNull(json['spectrumStyle'])?.clamp(0, 3).toInt() ?? 0),
    scrobbleLastFm: _boolOr(json['scrobbleLastFm'], false),
    lastFmUsername: _stringOrNull(json['lastFmUsername']),
    lastFmApiKey: _stringOrNull(json['lastFmApiKey']),
    lastFmApiSecret: _stringOrNull(json['lastFmApiSecret']),
    lastFmSessionKey: _stringOrNull(json['lastFmSessionKey']),
    scrobbleListenBrainz: _boolOr(json['scrobbleListenBrainz'], false),
    listenBrainzToken: _stringOrNull(json['listenBrainzToken']),
    listenBrainzUsername: _stringOrNull(json['listenBrainzUsername']),
    accentMode:
        enumByName(AccentMode.values, json['accentMode']) ?? AccentMode.off,
    accentColor: _argbColorOrNull(json['accentColor']),
    stereoWidth: (_finiteNumberOrNull(json['stereoWidth'])?.toDouble() ?? 1.0)
        .clamp(0.0, 2.0)
        .toDouble(),
    haasMs: (_finiteNumberOrNull(json['haasMs'])?.toDouble() ?? 0.0)
        .clamp(0.0, 25.0)
        .toDouble(),
    discordRpc: _boolOr(json['discordRpc'], platformDefaultDiscordRpc()),
    materialYou: _boolOr(json['materialYou'], false),
    hardwareAcceleration: _boolOr(json['hardwareAcceleration'], true),
    closeToTray: _boolOr(json['closeToTray'], true),
    reduceMotion: _boolOr(json['reduceMotion'], false),
    showTitleBar: _boolOr(json['showTitleBar'], true),
    language: _stringOrNull(json['language']) ?? '',
    loaded: true,
  );
}

Map<String, dynamic> encodeBackup({
  required SettingsState settings,
  required List<Playlist> playlists,
  required List<String> folders,
  DateTime? exported,
}) => {
  'format': kBackupFormat,
  'version': kBackupVersion,
  'exported': (exported ?? DateTime.now().toUtc()).toIso8601String(),
  'settings': settingsToJson(settings),
  'playlists': [for (final p in playlists) p.toJson()],
  'folders': folders,
};

SettingsBackupPayload? decodeBackup(Object? raw) {
  final map = _stringKeyedMap(raw);
  if (map == null) return null;
  if (map['format'] != kBackupFormat) return null;
  final version = map['version'];
  if (version is! int || version < 1 || version > kBackupVersion) return null;
  final settings = _stringKeyedMap(map['settings']);
  if (settings == null) return null;

  final playlists = <Playlist>[];
  final playlistsRaw = map['playlists'];
  if (playlistsRaw is List) {
    for (final item in playlistsRaw) {
      final playlist = _stringKeyedMap(item);
      if (playlist == null) continue;
      try {
        playlists.add(Playlist.fromJson(playlist));
      } catch (_) {}
    }
  }

  final folders = <String>[];
  final foldersRaw = map['folders'];
  if (foldersRaw is List) {
    for (final item in foldersRaw) {
      if (item is String && item.trim().isNotEmpty) folders.add(item.trim());
    }
  }

  return SettingsBackupPayload(
    settings: settings,
    playlists: playlists,
    folders: folders,
  );
}

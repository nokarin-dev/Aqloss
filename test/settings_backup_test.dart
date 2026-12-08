import 'dart:convert';

import 'package:aqloss/models/playlist.dart';
import 'package:aqloss/models/track.dart';
import 'package:aqloss/providers/settings_provider.dart';
import 'package:aqloss/services/settings_backup_service.dart';
import 'package:aqloss/theme/ui_framework.dart';
import 'package:aqloss/util/eq_presets.dart';
import 'package:aqloss/util/notices.dart';
import 'package:aqloss/util/settings_backup.dart';
import 'package:flutter_test/flutter_test.dart';

Track _t(String path) => Track(
  path: path,
  durationSecs: 1,
  sampleRate: 44100,
  channels: 2,
  format: 'FLAC',
  fileSizeBytes: 1,
);

void main() {
  test('backup roundtrip keeps settings, playlists, and folders', () {
    final settings = SettingsState(
      outputMode: AudioOutputMode.exclusive,
      selectedDeviceId: 'hw:0',
      gaplessPlayback: false,
      crossfade: CrossfadeMode.medium,
      replayGainMode: ReplayGainMode.album,
      replayGainPreamp: -3.5,
      skipSilence: true,
      playbackSpeed: 1.25,
      eqEnabled: true,
      eqGains: const [1, 2, 0, 0, 0, 0, 0, 0, 0, -1],
      eqUserPresets: const [
        EqPreset(name: 'Night', gains: [2, 1, 0, 0, 0, 0, 0, 0, 1, 2]),
      ],
      themeMode: ThemeMode.light,
      uiFramework: UiFramework.material3,
      shortcuts: const {ShortcutAction.search: 'Ctrl+K'},
      lastFmSessionKey: 'sess',
      listenBrainzToken: 'tok',
      hardwareAcceleration: false,
      closeToTray: false,
      reduceMotion: true,
      showTitleBar: false,
      language: 'de',
      loaded: true,
    );
    final playlists = [
      Playlist(
        id: '1',
        name: 'Late',
        createdAt: DateTime.utc(2026, 1, 2),
        tracks: [_t('/a.flac')],
      ),
    ];
    final encoded = encodeBackup(
      settings: settings,
      playlists: playlists,
      folders: const ['/music'],
      exported: DateTime.utc(2026, 8, 31),
    );
    expect(encoded['format'], kBackupFormat);
    expect(encoded['version'], kBackupVersion);

    final payload = decodeBackup(encoded)!;
    expect(payload.folders, ['/music']);
    expect(payload.playlists.single.name, 'Late');
    expect(payload.playlists.single.tracks.single.path, '/a.flac');

    final restored = settingsFromJson(payload.settings);
    expect(restored.outputMode, AudioOutputMode.exclusive);
    expect(restored.selectedDeviceId, 'hw:0');
    expect(restored.crossfade, CrossfadeMode.medium);
    expect(restored.replayGainMode, ReplayGainMode.album);
    expect(restored.replayGainPreamp, -3.5);
    expect(restored.eqUserPresets.single.name, 'Night');
    expect(restored.shortcuts[ShortcutAction.search], 'Ctrl+K');
    expect(restored.lastFmSessionKey, 'sess');
    expect(restored.listenBrainzToken, 'tok');
    expect(restored.hardwareAcceleration, isFalse);
    expect(restored.closeToTray, isFalse);
    expect(restored.reduceMotion, isTrue);
    expect(restored.showTitleBar, isFalse);
    expect(restored.language, 'de');
    expect(restored.playbackSpeed, 1.25);
    expect(restored.uiFramework, UiFramework.material3);
  });

  test('decodeBackup rejects the wrong format', () {
    expect(
      decodeBackup({'format': 'nope', 'version': 1, 'settings': {}}),
      isNull,
    );
    expect(
      decodeBackup({'format': kBackupFormat, 'version': 99, 'settings': {}}),
      isNull,
    );
    expect(decodeBackup('not json'), isNull);
  });

  test('malformed setting types fall back without throwing', () {
    final restored = settingsFromJson({
      'selectedDeviceId': 42,
      'gaplessPlayback': 'false',
      'crossfade': {'unexpected': true},
      'replayGainPreamp': 'loud',
      'playbackSpeed': double.infinity,
      'eqGains': [2, 'invalid', double.nan, 1e308],
      'eqUserPresets': [
        {'name': 42, 'gains': [1]},
        {'name': 'Valid preset', 'gains': ['invalid', double.infinity, 3]},
      ],
      'shortcuts': {'search': 42, 7: 'Ctrl+K'},
      'showTitleBar': 1,
      'spectrumStyle': 1e308,
      'accentColor': 1e308,
    });

    expect(restored.selectedDeviceId, isNull);
    expect(restored.gaplessPlayback, isTrue);
    expect(restored.crossfade, CrossfadeMode.off);
    expect(restored.replayGainPreamp, 0);
    expect(restored.playbackSpeed, 1);
    expect(restored.eqGains.first, 2);
    expect(restored.eqGains[1], 12);
    expect(restored.eqGains.skip(2).every((gain) => gain == 0), isTrue);
    expect(restored.eqUserPresets.single.name, 'Valid preset');
    expect(restored.eqUserPresets.single.gains.first, 3);
    expect(restored.shortcuts, isEmpty);
    expect(restored.showTitleBar, isTrue);
    expect(restored.spectrumStyle, 3);
    expect(restored.accentColor, isNull);
  });

  test('decodeBackup rejects non-string keys in settings maps', () {
    expect(
      decodeBackup({
        'format': kBackupFormat,
        'version': 1,
        'settings': {1: 'unexpected'},
      }),
      isNull,
    );
  });

  test('parseBackupText names invalid files for the user', () {
    expect(
      SettingsBackupService.parseBackupText('not-json').error,
      kBackupFailedMessage,
    );
    expect(
      SettingsBackupService.parseBackupText(
        jsonEncode({'format': 'other', 'version': 1, 'settings': {}}),
      ).error,
      kBackupInvalidMessage,
    );
  });

  test('unknown enum names fall back instead of crashing', () {
    final restored = settingsFromJson({
      'outputMode': 'bitperfect',
      'crossfade': 'forever',
      'eqGains': [99, -99],
    });
    expect(restored.outputMode, AudioOutputMode.system);
    expect(restored.crossfade, CrossfadeMode.off);
    expect(restored.eqGains.first, 12.0);
    expect(restored.eqGains[1], -12.0);
    expect(restored.closeToTray, isTrue);
    expect(restored.showTitleBar, isTrue);
  });
}

import 'dart:math' as math;
import 'dart:typed_data';

/// Waveform used by one synth voice.
enum _Wave { pulse, thinPulse, triangle, sine }

/// One 16th-note step of a layer: a MIDI note, or `null` for a rest.
typedef StepMap = List<int?>;

/// Sound effects the game asks for. Each is rendered once at start-up.
enum ChiptuneEffect {
  jump,
  doubleJump,
  dash,
  coin,
  star,
  checkpoint,
  power,
  hurt,
  shield,
  complete,
  gameOver,
}

/// A tiny offline chiptune renderer.
///
/// The game deliberately ships no audio files: every loop and effect is
/// synthesised from note data the first time the app starts, then encoded as a
/// plain PCM WAV in memory. That keeps the APK small, keeps the music royalty
/// free and makes the soundtrack tweakable from code.
class Chiptune {
  const Chiptune._();

  /// 32 kHz mono is plenty for square/triangle voices and keeps the WAV small.
  static const int sampleRate = 32000;

  static const int _stepsPerBar = 16;

  /// Warm, unhurried loop for the menus.
  static Uint8List menuTheme() => _renderSong(_menuSong());

  /// Bouncy main loop used while playing a level.
  static Uint8List playTheme() => _renderSong(_playSong());

  static Uint8List effect(ChiptuneEffect kind) => switch (kind) {
        ChiptuneEffect.jump =>
          _renderFx(_sweep(430, 780, 0.10, _Wave.pulse, 0.32)),
        ChiptuneEffect.doubleJump =>
          _renderFx(_sweep(620, 1080, 0.11, _Wave.thinPulse, 0.28)),
        ChiptuneEffect.dash =>
          _renderFx(_sweep(1150, 380, 0.16, _Wave.thinPulse, 0.22)),
        ChiptuneEffect.coin => _renderFx(
            _notes([(0, 88, 0.06, _Wave.pulse), (0.06, 95, 0.12, _Wave.pulse)],
                0.30),
          ),
        ChiptuneEffect.star => _renderFx(
            _notes([
              (0, 84, 0.05, _Wave.thinPulse),
              (0.05, 91, 0.09, _Wave.thinPulse)
            ], 0.26),
          ),
        ChiptuneEffect.checkpoint => _renderFx(
            _notes([(0, 79, 0.08, _Wave.pulse), (0.08, 84, 0.14, _Wave.pulse)],
                0.26),
          ),
        ChiptuneEffect.power => _renderFx(
            _notes([
              (0, 72, 0.05, _Wave.thinPulse),
              (0.05, 76, 0.05, _Wave.thinPulse),
              (0.10, 79, 0.05, _Wave.thinPulse),
              (0.15, 84, 0.16, _Wave.thinPulse),
            ], 0.28),
          ),
        ChiptuneEffect.hurt =>
          _renderFx(_sweep(420, 110, 0.30, _Wave.thinPulse, 0.30)),
        ChiptuneEffect.shield =>
          _renderFx(_sweep(900, 240, 0.22, _Wave.sine, 0.24)),
        ChiptuneEffect.complete => _renderFx(
            _notes([
              (0, 72, 0.10, _Wave.pulse),
              (0.10, 76, 0.10, _Wave.pulse),
              (0.20, 79, 0.10, _Wave.pulse),
              (0.30, 84, 0.30, _Wave.pulse),
            ], 0.30),
          ),
        ChiptuneEffect.gameOver => _renderFx(
            _notes([
              (0, 67, 0.16, _Wave.triangle),
              (0.16, 63, 0.16, _Wave.triangle),
              (0.32, 60, 0.16, _Wave.triangle),
              (0.48, 55, 0.40, _Wave.triangle),
            ], 0.30),
          ),
      };

  // ---------------------------------------------------------------- songs

  static _Song _menuSong() {
    // C — Am — F — G, played twice with a softer second half.
    const chords = <List<int>>[
      [48, 52, 55],
      [45, 48, 52],
      [41, 45, 48],
      [43, 47, 50],
      [48, 52, 55],
      [45, 48, 52],
      [41, 45, 48],
      [43, 47, 50],
    ];
    final lead = _melody(const [
      [(0, 76, 0.9), (4, 79, 0.9), (6, 81, 0.9), (8, 79, 1.4), (12, 76, 1.6)],
      [(0, 72, 0.9), (4, 76, 0.9), (8, 79, 1.4), (12, 76, 1.6)],
      [(0, 77, 0.9), (4, 81, 0.9), (6, 84, 0.9), (8, 81, 1.4), (12, 79, 1.6)],
      [(0, 83, 0.9), (4, 79, 0.9), (8, 74, 1.2), (12, 79, 1.8)],
      [(0, 76, 0.9), (4, 79, 0.9), (6, 81, 0.9), (8, 84, 1.4), (12, 81, 1.6)],
      [(0, 79, 0.9), (4, 76, 0.9), (8, 72, 1.4), (12, 76, 1.6)],
      [(0, 77, 0.9), (4, 81, 0.9), (8, 84, 1.4), (12, 81, 1.6)],
      [(0, 79, 1.0), (4, 74, 1.0), (8, 72, 2.4)],
    ]);
    return _Song(
      bpm: 92,
      lead: lead,
      harmony:
          _arp(chords, octave: 12, gain: 0.10, pattern: const [0, 1, 2, 1]),
      bass: _bassLine(chords, octave: 0, pattern: const [0, 8]),
      kick: _drum(const [0, 8], 8),
      snare: _drum(const [12], 8),
      hat: _drum(const [4, 12], 8),
      leadWave: _Wave.pulse,
      leadGain: 0.26,
    );
  }

  static _Song _playSong() {
    // C — G — Am — F, the classic upbeat platformer turn-around.
    const chords = <List<int>>[
      [48, 52, 55],
      [43, 47, 50],
      [45, 48, 52],
      [41, 45, 48],
      [48, 52, 55],
      [43, 47, 50],
      [45, 48, 52],
      [41, 45, 48],
    ];
    final lead = _melody(const [
      [
        (0, 72, 0.5),
        (2, 76, 0.5),
        (4, 79, 0.5),
        (6, 76, 0.5),
        (8, 81, 0.9),
        (11, 79, 0.5),
        (13, 76, 0.9)
      ],
      [
        (0, 74, 0.5),
        (2, 79, 0.5),
        (4, 83, 0.5),
        (6, 79, 0.5),
        (8, 86, 0.9),
        (11, 83, 0.5),
        (13, 79, 0.9)
      ],
      [
        (0, 72, 0.5),
        (2, 76, 0.5),
        (4, 81, 0.5),
        (6, 76, 0.5),
        (8, 84, 0.9),
        (11, 81, 0.5),
        (13, 76, 0.9)
      ],
      [
        (0, 77, 0.5),
        (2, 81, 0.5),
        (4, 84, 0.5),
        (6, 81, 0.5),
        (8, 79, 0.9),
        (11, 77, 0.5),
        (13, 74, 0.9)
      ],
      [
        (0, 72, 0.5),
        (2, 76, 0.5),
        (4, 79, 0.5),
        (6, 84, 0.5),
        (8, 83, 0.9),
        (11, 81, 0.5),
        (13, 79, 0.9)
      ],
      [
        (0, 79, 0.5),
        (2, 83, 0.5),
        (4, 86, 0.5),
        (6, 83, 0.5),
        (8, 81, 0.9),
        (11, 79, 0.5),
        (13, 76, 0.9)
      ],
      [
        (0, 76, 0.5),
        (2, 81, 0.5),
        (4, 84, 0.5),
        (6, 81, 0.5),
        (8, 79, 0.9),
        (11, 76, 0.5),
        (13, 72, 0.9)
      ],
      [
        (0, 77, 0.5),
        (2, 81, 0.5),
        (4, 86, 0.5),
        (6, 84, 0.5),
        (8, 81, 1.4),
        (13, 79, 0.9)
      ],
    ]);
    return _Song(
      bpm: 126,
      lead: lead,
      harmony:
          _arp(chords, octave: 12, gain: 0.07, pattern: const [0, 2, 1, 2]),
      bass: _bassLine(chords, octave: 0, pattern: const [0, 4, 8, 12]),
      kick: _drum(const [0, 6, 8, 14], 8),
      snare: _drum(const [4, 12], 8),
      hat: _drum(const [2, 6, 10, 14], 8),
      leadWave: _Wave.pulse,
      leadGain: 0.26,
    );
  }

  /// Expands `[step, midi, lengthInSteps]` events into a 16th-note map.
  static StepMap _melody(List<List<(int, int, double)>> bars) {
    final map = List<int?>.filled(bars.length * _stepsPerBar, null);
    for (var bar = 0; bar < bars.length; bar++) {
      for (final (step, midi, _) in bars[bar]) {
        map[bar * _stepsPerBar + step] = midi;
      }
    }
    return map;
  }

  /// Chord arpeggio in eighth notes: `pattern` indexes the chord tones.
  static StepMap _arp(
    List<List<int>> chords, {
    required int octave,
    required double gain,
    required List<int> pattern,
  }) {
    final map = List<int?>.filled(chords.length * _stepsPerBar, null);
    for (var bar = 0; bar < chords.length; bar++) {
      final tones = chords[bar];
      for (var i = 0; i < 8; i++) {
        final tone = tones[pattern[i % pattern.length] % tones.length];
        map[bar * _stepsPerBar + i * 2] = tone + octave;
      }
    }
    return map;
  }

  static StepMap _bassLine(
    List<List<int>> chords, {
    required int octave,
    required List<int> pattern,
  }) {
    final map = List<int?>.filled(chords.length * _stepsPerBar, null);
    for (var bar = 0; bar < chords.length; bar++) {
      for (var i = 0; i < pattern.length; i++) {
        final root = chords[bar][0] - 12 + octave;
        map[bar * _stepsPerBar + pattern[i]] = i.isOdd ? root + 7 : root;
      }
    }
    return map;
  }

  /// Repeats a one-bar drum cell across every bar.
  static List<bool> _drum(List<int> steps, int bars) {
    final list = List<bool>.filled(bars * _stepsPerBar, false);
    for (var bar = 0; bar < bars; bar++) {
      for (final step in steps) {
        list[bar * _stepsPerBar + step] = true;
      }
    }
    return list;
  }

  // ------------------------------------------------------------- rendering

  static Uint8List _renderSong(_Song song) {
    final stepSeconds = 60 / song.bpm / 4;
    final totalSteps = song.lead.length;
    final tail = (sampleRate * 1.2).round();
    final total = (totalSteps * stepSeconds * sampleRate).round() + tail;
    final mix = Float32List(total);

    void voice(
      int step,
      int midi,
      double gain,
      _Wave wave, {
      double lengthSteps = 0.92,
      double decay = 2.6,
      double attack = 0.006,
    }) {
      final start = (step * stepSeconds * sampleRate).round();
      final length = (lengthSteps * stepSeconds * sampleRate).round();
      final freq = 440.0 * math.pow(2, (midi - 69) / 12.0);
      var phase = 0.0;
      for (var i = 0; i < length; i++) {
        final index = start + i;
        if (index >= total) break;
        final t = i / sampleRate;
        final env = math.min(1.0, t / attack) * math.exp(-t * decay);
        phase += freq / sampleRate;
        mix[index] += _sample(wave, phase) * env * gain;
      }
    }

    for (var step = 0; step < totalSteps; step++) {
      final lead = song.lead[step];
      if (lead != null) {
        voice(step, lead, song.leadGain, song.leadWave,
            lengthSteps: 1.8, decay: 2.2);
      }
      final harmony = song.harmony[step];
      if (harmony != null) {
        voice(step, harmony, 0.085, _Wave.thinPulse,
            lengthSteps: 0.7, decay: 4.5);
      }
      final bass = song.bass[step];
      if (bass != null) {
        voice(step, bass, 0.15, _Wave.triangle, lengthSteps: 1.9, decay: 1.6);
      }
      final start = (step * stepSeconds * sampleRate).round();
      if (song.kick[step]) {
        _kick(mix, start, total);
      }
      if (song.snare[step]) {
        _noiseBurst(mix, start, total, 0.055, 0.10, 0.55);
      }
      if (song.hat[step]) {
        _noiseBurst(mix, start, total, 0.028, 0.05, 0.9);
      }
    }

    _echo(mix, (sampleRate * 0.148).round(), 0.24);
    _fadeEdges(mix, (sampleRate * 0.02).round());
    return _encodeWav(mix);
  }

  static Uint8List _renderFx(_Fx fx) {
    final total = (fx.seconds * sampleRate).round();
    final mix = Float32List(total);
    var cursor = 0;
    for (final note in fx.notes) {
      final start = cursor + (note.start * sampleRate).round();
      final length = (note.seconds * sampleRate).round();
      var phase = 0.0;
      for (var i = 0; i < length; i++) {
        final index = start + i;
        if (index >= total) break;
        final t = i / sampleRate;
        final env = math.min(1.0, t / 0.004) *
            math.exp(-(t / math.max(0.01, note.seconds)) * 3.2);
        final freq = note.from + (note.to - note.from) * (i / length);
        phase += freq / sampleRate;
        mix[index] += _sample(note.wave, phase) * env * fx.gain;
      }
    }
    _fadeEdges(mix, (sampleRate * 0.006).round());
    return _encodeWav(mix);
  }

  static double _sample(_Wave wave, double phase) {
    final p = phase % 1.0;
    return switch (wave) {
      _Wave.pulse => p < 0.5 ? 0.55 : -0.55,
      _Wave.thinPulse => p < 0.25 ? 0.6 : -0.35,
      _Wave.triangle => (p < 0.5 ? 4 * p - 1 : 3 - 4 * p) * 0.9,
      _Wave.sine => math.sin(p * 2 * math.pi),
    };
  }

  static void _kick(Float32List mix, int start, int total) {
    const duration = 0.13;
    final length = (duration * sampleRate).round();
    var phase = 0.0;
    for (var i = 0; i < length; i++) {
      final index = start + i;
      if (index >= total) break;
      final t = i / sampleRate;
      final freq = 150 * math.exp(-t * 26) + 42;
      final env = math.exp(-t * 12);
      phase += freq / sampleRate;
      mix[index] += math.sin(phase * 2 * math.pi) * env * 0.34;
    }
  }

  static void _noiseBurst(
    Float32List mix,
    int start,
    int total,
    double duration,
    double gain,
    double brightness,
  ) {
    final length = (duration * sampleRate).round();
    var seed = 0x2f6e2b1 ^ start;
    var previous = 0.0;
    for (var i = 0; i < length; i++) {
      final index = start + i;
      if (index >= total) break;
      seed = (seed * 1103515245 + 12345) & 0x7fffffff;
      final white = (seed / 0x7fffffff) * 2 - 1;
      // One-pole low-pass keeps the hats from sounding like radio static.
      previous = previous * brightness + white * (1 - brightness);
      final env = math.exp(-(i / length) * 5.5);
      mix[index] += previous * env * gain;
    }
  }

  /// Simple feedback delay that gives the loops a little air.
  static void _echo(Float32List mix, int delay, double feedback) {
    for (var i = delay; i < mix.length; i++) {
      mix[i] += mix[i - delay] * feedback;
    }
  }

  static void _fadeEdges(Float32List mix, int samples) {
    final n = math.min(samples, mix.length ~/ 2);
    for (var i = 0; i < n; i++) {
      final gain = i / n;
      mix[i] *= gain;
      mix[mix.length - 1 - i] *= gain;
    }
  }

  static Uint8List _encodeWav(Float32List samples) {
    var peak = 0.0;
    for (final sample in samples) {
      final value = sample.abs();
      if (value > peak) peak = value;
    }
    final scale = peak > 0.0001 ? 0.86 / peak : 1.0;

    final data = ByteData(samples.length * 2);
    for (var i = 0; i < samples.length; i++) {
      final value = (samples[i] * scale * 32767).clamp(-32768.0, 32767.0);
      data.setInt16(i * 2, value.round(), Endian.little);
    }

    const headerSize = 44;
    final wav = ByteData(headerSize + data.lengthInBytes);
    void ascii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        wav.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    ascii(0, 'RIFF');
    wav.setUint32(4, 36 + data.lengthInBytes, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    wav.setUint32(16, 16, Endian.little);
    wav.setUint16(20, 1, Endian.little); // PCM
    wav.setUint16(22, 1, Endian.little); // mono
    wav.setUint32(24, sampleRate, Endian.little);
    wav.setUint32(28, sampleRate * 2, Endian.little);
    wav.setUint16(32, 2, Endian.little);
    wav.setUint16(34, 16, Endian.little);
    ascii(36, 'data');
    wav.setUint32(40, data.lengthInBytes, Endian.little);

    final out = Uint8List(headerSize + data.lengthInBytes);
    out.setRange(0, headerSize, wav.buffer.asUint8List());
    out.setRange(headerSize, out.length, data.buffer.asUint8List());
    return out;
  }

  // ------------------------------------------------------------ fx helpers

  static _Fx _sweep(
    double from,
    double to,
    double seconds,
    _Wave wave,
    double gain,
  ) =>
      _Fx(
        seconds: seconds + 0.05,
        gain: gain,
        notes: [_FxNote(0, from, to, seconds, wave)],
      );

  static _Fx _notes(List<(double, int, double, _Wave)> spec, double gain) {
    var end = 0.0;
    final notes = <_FxNote>[];
    for (final (start, midi, seconds, wave) in spec) {
      final freq = 440.0 * math.pow(2, (midi - 69) / 12.0);
      notes.add(_FxNote(start, freq, freq, seconds, wave));
      end = math.max(end, start + seconds);
    }
    return _Fx(seconds: end + 0.05, gain: gain, notes: notes);
  }
}

/// Fixed note data for one rendered loop.
class _Song {
  const _Song({
    required this.bpm,
    required this.lead,
    required this.harmony,
    required this.bass,
    required this.kick,
    required this.snare,
    required this.hat,
    required this.leadWave,
    required this.leadGain,
  });

  final int bpm;
  final StepMap lead;
  final StepMap harmony;
  final StepMap bass;
  final List<bool> kick;
  final List<bool> snare;
  final List<bool> hat;
  final _Wave leadWave;
  final double leadGain;
}

class _Fx {
  const _Fx({required this.seconds, required this.gain, required this.notes});

  final double seconds;
  final double gain;
  final List<_FxNote> notes;
}

class _FxNote {
  const _FxNote(this.start, this.from, this.to, this.seconds, this.wave);

  final double start;
  final double from;
  final double to;
  final double seconds;
  final _Wave wave;
}

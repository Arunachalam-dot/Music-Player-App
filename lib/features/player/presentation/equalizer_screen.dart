import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:audio_service/audio_service.dart';
import 'package:music_player_with_ads/core/services/service_locator.dart';
import 'package:music_player_with_ads/core/services/audio_handler.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';

class EqualizerScreen extends StatefulWidget {
  const EqualizerScreen({super.key});

  @override
  State<EqualizerScreen> createState() => _EqualizerScreenState();
}

class _EqualizerScreenState extends State<EqualizerScreen> {
  final _audioHandler = getIt<AudioHandler>() as MusicHandler;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      appBar: AppBar(
        title: Text('Frequency Lab', style: Theme.of(context).textTheme.displayMedium),
        centerTitle: true,
      ),
      body: FutureBuilder<AndroidEqualizerParameters>(
        future: _audioHandler.equalizer.parameters,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AuraColors.neonCyan));
          }
          if (snapshot.hasError || snapshot.data == null) {
            return Center(child: Text("Calibration Error: ${snapshot.error}", style: const TextStyle(color: Colors.redAccent)));
          }
          
          final params = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32),
            child: Column(
              children: [
                _buildHeader(),
                const SizedBox(height: 48),
                Expanded(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: params.bands.map((band) => _buildAuraSlider(band, params)).toList(),
                  ),
                ),
                const SizedBox(height: 48),
                _buildInfoSection(),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader() {
    return StreamBuilder<bool>(
      stream: _audioHandler.equalizer.enabledStream,
      builder: (context, snapshot) {
        final isEnabled = snapshot.data ?? false;
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: AppTheme.glassDecoration(opacity: 0.1),
          child: Row(
            children: [
              const Icon(Icons.graphic_eq_rounded, color: AuraColors.neonCyan),
              const SizedBox(width: 12),
              Text(
                'Sonic Profile: ${isEnabled ? "ACTIVE" : "BYPASSED"}',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Switch(
                value: isEnabled,
                activeColor: AuraColors.neonCyan,
                onChanged: (val) => _audioHandler.equalizer.setEnabled(val),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAuraSlider(AndroidEqualizerBand band, AndroidEqualizerParameters params) {
    return StreamBuilder<double>(
      stream: band.gainStream,
      builder: (context, snapshot) {
        final currentGain = snapshot.data ?? band.gain;
        return Column(
          children: [
            Expanded(
              child: RotatedBox(
                quarterTurns: 3,
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                    activeTrackColor: AuraColors.neonCyan,
                    inactiveTrackColor: Colors.white10,
                    thumbColor: AuraColors.neonCyan,
                    overlayColor: AuraColors.neonCyan.withAlpha(51),
                  ),
                  child: Slider(
                    min: params.minDecibels,
                    max: params.maxDecibels,
                    value: currentGain,
                    onChanged: (val) => band.setGain(val),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${(band.centerFrequency / 1000).round()}Hz',
              style: const TextStyle(fontSize: 10, color: Colors.white38, fontWeight: FontWeight.bold),
            ),
          ],
        );
      }
    );
  }

  Widget _buildInfoSection() {
    return const Column(
      children: [
        Icon(Icons.info_outline_rounded, color: Colors.white24, size: 20),
        SizedBox(height: 8),
        Text(
          'HARDWARE ACCELERATION ENABLED',
          style: TextStyle(color: Colors.white24, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 1),
        ),
      ],
    );
  }
}

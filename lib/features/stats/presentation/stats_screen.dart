import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:music_player_with_ads/core/theme/app_theme.dart';
import 'package:music_player_with_ads/core/services/listening_stats_manager.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AuraColors.obsidian,
      body: Consumer<ListeningStatsManager>(
        builder: (context, stats, _) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                expandedHeight: 120,
                pinned: true,
                backgroundColor: AuraColors.obsidian,
                flexibleSpace: FlexibleSpaceBar(
                  titlePadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  title: const Text(
                    'Listening Stats',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  background: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AuraColors.deepPurple.withAlpha(60),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Total Time Card
                      _buildTotalTimeCard(stats),
                      const SizedBox(height: 24),

                      // Weekly Chart
                      const Text('This Week', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _buildWeeklyChart(stats),
                      const SizedBox(height: 32),

                      // Top Songs
                      const Text('Top Songs', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _buildTopSongs(stats),
                      const SizedBox(height: 32),

                      // Top Artists
                      const Text('Top Artists', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 16),
                      _buildTopArtists(stats),
                      const SizedBox(height: 180),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTotalTimeCard(ListeningStatsManager stats) {
    final totalSeconds = stats.totalListenSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(8),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AuraColors.neonCyan.withAlpha(40), width: 1),
            boxShadow: [
              BoxShadow(color: AuraColors.neonCyan.withAlpha(15), blurRadius: 20, spreadRadius: -4),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'TOTAL LISTEN TIME',
                style: TextStyle(
                  color: Colors.white.withAlpha(100),
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 3,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$hours',
                    style: const TextStyle(
                      color: AuraColors.neonCyan,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6, left: 4),
                    child: Text('hr', style: TextStyle(color: Colors.white38, fontSize: 16)),
                  ),
                  const SizedBox(width: 16),
                  Text(
                    '$minutes',
                    style: const TextStyle(
                      color: AuraColors.neonCyan,
                      fontSize: 48,
                      fontWeight: FontWeight.bold,
                      height: 1,
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(bottom: 6, left: 4),
                    child: Text('min', style: TextStyle(color: Colors.white38, fontSize: 16)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeeklyChart(ListeningStatsManager stats) {
    final weekly = stats.weeklyListenSeconds;
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: Container(
          height: 200,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(6),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withAlpha(12)),
          ),
          child: CustomPaint(
            size: const Size(double.infinity, 160),
            painter: _WeeklyBarChartPainter(weekly),
          ),
        ),
      ),
    );
  }

  Widget _buildTopSongs(ListeningStatsManager stats) {
    final topSongs = stats.topSongsByPlayCount;
    if (topSongs.isEmpty) {
      return const Text('No data yet. Start listening!', style: TextStyle(color: Colors.white24));
    }

    return Column(
      children: topSongs.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final data = entry.value.value;
        final playCount = data['playCount'] as int;
        final title = data['title'] as String? ?? 'Unknown';
        final artist = data['artist'] as String? ?? 'Unknown';

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withAlpha(8)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '#$rank',
                  style: TextStyle(
                    color: rank <= 3 ? AuraColors.neonCyan : Colors.white38,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                    Text(artist, style: const TextStyle(color: Colors.white38, fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AuraColors.neonCyan.withAlpha(20),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$playCount plays',
                  style: const TextStyle(color: AuraColors.neonCyan, fontSize: 11, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildTopArtists(ListeningStatsManager stats) {
    final topArtists = stats.topArtistsByTime;
    if (topArtists.isEmpty) {
      return const Text('No data yet. Start listening!', style: TextStyle(color: Colors.white24));
    }

    return Column(
      children: topArtists.asMap().entries.map((entry) {
        final rank = entry.key + 1;
        final artist = entry.value.key;
        final seconds = entry.value.value;
        final minutes = seconds ~/ 60;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withAlpha(6),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withAlpha(8)),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '#$rank',
                  style: TextStyle(
                    color: rank <= 3 ? AuraColors.electricMagenta : Colors.white38,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(artist, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              ),
              Text(
                '${minutes}m',
                style: TextStyle(color: AuraColors.electricMagenta.withAlpha(180), fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class _WeeklyBarChartPainter extends CustomPainter {
  final List<MapEntry<String, int>> data;
  _WeeklyBarChartPainter(this.data);

  static const _dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  @override
  void paint(Canvas canvas, Size size) {
    if (data.isEmpty) return;

    final maxSeconds = data.map((e) => e.value).fold(0, math.max);
    final maxVal = maxSeconds > 0 ? maxSeconds.toDouble() : 1.0;

    final barWidth = (size.width - 40) / 7;
    final barMaxHeight = size.height - 30;

    for (int i = 0; i < data.length && i < 7; i++) {
      final x = 20 + i * barWidth + barWidth * 0.2;
      final barW = barWidth * 0.6;
      final barH = (data[i].value / maxVal) * barMaxHeight;
      final y = barMaxHeight - barH;

      // Bar
      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, barW, barH),
        const Radius.circular(4),
      );

      final paint = Paint()
        ..shader = const LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [AuraColors.deepPurple, AuraColors.neonCyan],
        ).createShader(Rect.fromLTWH(x, y, barW, barH));

      canvas.drawRRect(barRect, paint);

      // Glow
      final glowPaint = Paint()
        ..color = AuraColors.neonCyan.withAlpha(30)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawRRect(barRect, glowPaint);

      // Day label
      final date = DateTime.parse(data[i].key);
      final label = _dayLabels[date.weekday - 1];
      final textPainter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(color: Colors.white.withAlpha(100), fontSize: 10),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x + (barW - textPainter.width) / 2, size.height - 20));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

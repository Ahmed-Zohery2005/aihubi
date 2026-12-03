import 'package:aihubi/core/catalog/domain/catalog_models.dart';
import 'package:aihubi/core/catalog/domain/ranking.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// User-facing names, descriptions and icons for catalog types.
extension ModalityCopy on Modality {
  String get title => switch (this) {
    Modality.video => 'Video',
    Modality.image => 'Image',
    Modality.text => 'Text',
    Modality.audio => 'Audio',
  };

  String get tagline => switch (this) {
    Modality.video => 'Text-to-video and image-to-video generators.',
    Modality.image => 'Image generators ranked by blind human votes.',
    Modality.text => 'Language models by benchmark intelligence.',
    Modality.audio => 'Voices for speech, and transcription accuracy.',
  };

  IconData get icon => switch (this) {
    Modality.video => AppIcons.filmSlate,
    Modality.image => AppIcons.image,
    Modality.text => AppIcons.textAa,
    Modality.audio => AppIcons.waveform,
  };
}

extension RankingTaskCopy on RankingTask {
  String get label => switch (this) {
    RankingTask.textToVideo => 'Text to video',
    RankingTask.imageToVideo => 'Image to video',
    RankingTask.textToImage => 'Text to image',
    RankingTask.llmIntelligence => 'Overall intelligence',
    RankingTask.openWeightLlm => 'Open-weights models',
    RankingTask.textToSpeech => 'Text to speech',
    RankingTask.speechToText => 'Speech to text',
  };

  String get hint => switch (this) {
    RankingTask.textToVideo => 'Generate a clip, with sound, from a prompt.',
    RankingTask.imageToVideo => 'Animate a still image into a clip.',
    RankingTask.textToImage => 'Generate an image from a prompt.',
    RankingTask.llmIntelligence =>
      'Reasoning, knowledge, coding and agentic work in one index.',
    RankingTask.openWeightLlm =>
      'Models you can download and run on your own hardware.',
    RankingTask.textToSpeech => 'Natural, expressive voices from text.',
    RankingTask.speechToText => 'Transcription accuracy on real audio.',
  };

  IconData get icon => switch (this) {
    RankingTask.textToVideo => AppIcons.filmStrip,
    RankingTask.imageToVideo => AppIcons.filmReel,
    RankingTask.textToImage => AppIcons.paintBrush,
    RankingTask.llmIntelligence => AppIcons.chatCircleText,
    RankingTask.openWeightLlm => AppIcons.lockOpen,
    RankingTask.textToSpeech => AppIcons.speakerHigh,
    RankingTask.speechToText => AppIcons.microphone,
  };
}

extension MetricCopy on Metric {
  String get explanation => switch (this) {
    Metric.elo =>
      'Arena Elo: people compare two anonymous outputs and pick the better '
          'one. A 100-point gap means the higher model wins about 64% of '
          'matchups.',
    Metric.benchmark =>
      'A composite score across many hard evaluations. Higher is better.',
    Metric.wer =>
      'Word error rate: the share of words transcribed wrongly. Lower is '
          'better.',
  };

  String format(double score) => switch (this) {
    Metric.wer => '${score.toStringAsFixed(2)}%',
    _ => score.round().toString(),
  };
}

extension RankingSortCopy on RankingSort {
  String get label => switch (this) {
    RankingSort.rank => 'Rank',
    RankingSort.cheapest => 'Cheapest',
    RankingSort.newest => 'Newest',
  };
}

/// "Nov 2026" from "2026-11".
String formatReleased(String? released) {
  if (released == null) return 'Not listed';
  final parts = released.split('-');
  if (parts.length < 2) return released;
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final month = int.tryParse(parts[1]);
  if (month == null || month < 1 || month > 12) return released;
  return '${months[month - 1]} ${parts[0]}';
}

String formatPrice(double? price) {
  if (price == null) return 'Not published';
  return price >= 100
      ? '\$${price.toStringAsFixed(0)}'
      : '\$${price.toStringAsFixed(2)}';
}

String formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

/// "1.2M", "48K", "730".
String formatCount(int value) {
  if (value >= 1000000) return '${(value / 1000000).toStringAsFixed(1)}M';
  if (value >= 1000) return '${(value / 1000).toStringAsFixed(1)}K';
  return '$value';
}

import 'package:aihubi/core/ai/domain/ai_capability.dart';
import 'package:aihubi/core/ai/domain/ai_model.dart';
import 'package:aihubi/core/theme/app_icons.dart';
import 'package:material_ui/material_ui.dart';

/// User-facing names, descriptions and icons for capabilities and tasks.
extension AiCapabilityCopy on AiCapability {
  String get title => switch (this) {
    AiCapability.text => 'Text',
    AiCapability.video => 'Video',
    AiCapability.classification => 'Classification',
  };

  String get tagline => switch (this) {
    AiCapability.text => 'Write, code, reason and translate with chat models.',
    AiCapability.video => 'Turn a prompt into a short clip with sound.',
    AiCapability.classification =>
      'Label text and images: sentiment, topics, safety.',
  };

  IconData get icon => switch (this) {
    AiCapability.text => AppIcons.textAa,
    AiCapability.video => AppIcons.filmSlate,
    AiCapability.classification => AppIcons.tag,
  };
}

extension AiTaskCopy on AiTask {
  String get label => switch (this) {
    AiTask.chat => 'Chat',
    AiTask.writing => 'Writing',
    AiTask.coding => 'Coding',
    AiTask.reasoning => 'Reasoning',
    AiTask.summarizing => 'Summarizing',
    AiTask.translation => 'Translation',
    AiTask.cinematic => 'Cinematic shot',
    AiTask.quickDraft => 'Quick draft',
    AiTask.verticalClip => 'Vertical clip',
    AiTask.sentiment => 'Sentiment',
    AiTask.topic => 'Custom labels',
    AiTask.emotion => 'Emotion',
    AiTask.language => 'Language',
    AiTask.moderation => 'Safety check',
    AiTask.imageLabeling => 'Image labels',
  };

  String get hint => switch (this) {
    AiTask.chat => 'Everyday questions and back-and-forth.',
    AiTask.writing => 'Drafts, rewrites, emails and posts.',
    AiTask.coding => 'Write, explain and fix code.',
    AiTask.reasoning => 'Hard problems that need careful steps.',
    AiTask.summarizing => 'Condense long text into the key points.',
    AiTask.translation => 'Move text between languages.',
    AiTask.cinematic => 'Polished, wide shots with controlled motion.',
    AiTask.quickDraft => 'Fast, cheap previews to iterate on ideas.',
    AiTask.verticalClip => '9:16 clips for phones and stories.',
    AiTask.sentiment => 'Is the text positive, negative or neutral?',
    AiTask.topic => 'Sort text into categories you define.',
    AiTask.emotion => 'Which feelings does the text express?',
    AiTask.language => 'Which language is this written in?',
    AiTask.moderation => 'Flag unsafe text or images.',
    AiTask.imageLabeling => 'What is in this picture?',
  };

  IconData get icon => switch (this) {
    AiTask.chat => AppIcons.chatCircleText,
    AiTask.writing => AppIcons.pencilLine,
    AiTask.coding => AppIcons.code,
    AiTask.reasoning => AppIcons.puzzlePiece,
    AiTask.summarizing => AppIcons.article,
    AiTask.translation => AppIcons.translate,
    AiTask.cinematic => AppIcons.filmStrip,
    AiTask.quickDraft => AppIcons.lightning,
    AiTask.verticalClip => AppIcons.deviceMobile,
    AiTask.sentiment => AppIcons.gauge,
    AiTask.topic => AppIcons.folders,
    AiTask.emotion => AppIcons.heart,
    AiTask.language => AppIcons.globe,
    AiTask.moderation => AppIcons.shieldCheck,
    AiTask.imageLabeling => AppIcons.image,
  };

  /// The input kind the task starts with in the classification screen.
  ModelInput get preferredInput =>
      this == AiTask.imageLabeling ? ModelInput.image : ModelInput.text;
}

extension TaskFitCopy on TaskFit {
  String get label => switch (this) {
    TaskFit.best => 'Best',
    TaskFit.good => 'Good',
  };
}

extension VideoAspectRatioCopy on VideoAspectRatio {
  String get label => switch (this) {
    VideoAspectRatio.landscape => '16:9',
    VideoAspectRatio.portrait => '9:16',
    VideoAspectRatio.square => '1:1',
  };

  double get value => switch (this) {
    VideoAspectRatio.landscape => 16 / 9,
    VideoAspectRatio.portrait => 9 / 16,
    VideoAspectRatio.square => 1,
  };
}

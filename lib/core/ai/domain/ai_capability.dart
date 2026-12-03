/// The broad kinds of work a provider can do.
enum AiCapability { text, video, classification }

/// A concrete job the user wants done. Every task belongs to one capability
/// and drives which models are recommended first.
enum AiTask {
  chat(AiCapability.text),
  writing(AiCapability.text),
  coding(AiCapability.text),
  reasoning(AiCapability.text),
  summarizing(AiCapability.text),
  translation(AiCapability.text),

  cinematic(AiCapability.video),
  quickDraft(AiCapability.video),
  verticalClip(AiCapability.video),

  sentiment(AiCapability.classification),
  topic(AiCapability.classification),
  emotion(AiCapability.classification),
  language(AiCapability.classification),
  moderation(AiCapability.classification),
  imageLabeling(AiCapability.classification);

  const AiTask(this.capability);

  final AiCapability capability;

  static List<AiTask> of(AiCapability capability) =>
      values.where((task) => task.capability == capability).toList();
}

/// How well a model suits a task. Models without an entry for a task are not
/// offered for it.
enum TaskFit {
  best,
  good;

  int get rank => switch (this) {
    TaskFit.best => 0,
    TaskFit.good => 1,
  };
}

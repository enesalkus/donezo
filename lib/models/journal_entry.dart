/// Model representing a single CBT Worry Journal reflection entry.
/// Captures the anxiety trigger, automatic anxious thought, realistic reframe,
/// and subjective anxiety ratings (1-10) before and after reframing.
class JournalEntry {
  final String id;
  final String trigger;
  final String worry;
  final String reframe;
  final int anxietyBefore;
  final int anxietyAfter;
  final DateTime createdAt;

  const JournalEntry({
    required this.id,
    required this.trigger,
    required this.worry,
    required this.reframe,
    required this.anxietyBefore,
    required this.anxietyAfter,
    required this.createdAt,
  });

  /// Creates a copy of this [JournalEntry] with the given fields replaced.
  JournalEntry copyWith({
    String? id,
    String? trigger,
    String? worry,
    String? reframe,
    int? anxietyBefore,
    int? anxietyAfter,
    DateTime? createdAt,
  }) {
    return JournalEntry(
      id: id ?? this.id,
      trigger: trigger ?? this.trigger,
      worry: worry ?? this.worry,
      reframe: reframe ?? this.reframe,
      anxietyBefore: anxietyBefore ?? this.anxietyBefore,
      anxietyAfter: anxietyAfter ?? this.anxietyAfter,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Converts this [JournalEntry] into a Map for SQLite persistence.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'trigger': trigger,
      'worry': worry,
      'reframe': reframe,
      'anxietyBefore': anxietyBefore,
      'anxietyAfter': anxietyAfter,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Creates a [JournalEntry] from a SQLite row Map.
  factory JournalEntry.fromMap(Map<String, dynamic> map) {
    return JournalEntry(
      id: map['id'] as String,
      trigger: map['trigger'] as String,
      worry: map['worry'] as String,
      reframe: map['reframe'] as String,
      anxietyBefore: map['anxietyBefore'] as int,
      anxietyAfter: map['anxietyAfter'] as int,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JournalEntry &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          trigger == other.trigger &&
          worry == other.worry &&
          reframe == other.reframe &&
          anxietyBefore == other.anxietyBefore &&
          anxietyAfter == other.anxietyAfter &&
          createdAt == other.createdAt;

  @override
  int get hashCode =>
      id.hashCode ^
      trigger.hashCode ^
      worry.hashCode ^
      reframe.hashCode ^
      anxietyBefore.hashCode ^
      anxietyAfter.hashCode ^
      createdAt.hashCode;
}

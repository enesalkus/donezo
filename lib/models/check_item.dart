/// Model representing a single home safety verification task.
/// Includes support for completed status, reassurance timestamp, vacation mode tag,
/// and future verification properties (photo confirmation and NFC tag ID).
class CheckItem {
  final String id;
  final String title;
  final bool isCompleted;
  final DateTime? completedAt;
  final bool isVacationItem;
  final String? photoPath;
  final String? nfcTagId;

  const CheckItem({
    required this.id,
    required this.title,
    this.isCompleted = false,
    this.completedAt,
    this.isVacationItem = false,
    this.photoPath,
    this.nfcTagId,
  });

  /// Creates a copy of this [CheckItem] with the given fields replaced.
  CheckItem copyWith({
    String? id,
    String? title,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    bool? isVacationItem,
    String? photoPath,
    bool clearPhotoPath = false,
    String? nfcTagId,
  }) {
    return CheckItem(
      id: id ?? this.id,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      isVacationItem: isVacationItem ?? this.isVacationItem,
      photoPath: clearPhotoPath ? null : (photoPath ?? this.photoPath),
      nfcTagId: nfcTagId ?? this.nfcTagId,
    );
  }

  /// Converts this [CheckItem] into a Map (ready for future persistence/database storage).
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'isCompleted': isCompleted ? 1 : 0,
      'completedAt': completedAt?.toIso8601String(),
      'isVacationItem': isVacationItem ? 1 : 0,
      'photoPath': photoPath,
      'nfcTagId': nfcTagId,
    };
  }

  /// Factory constructor to create a [CheckItem] from a Map.
  factory CheckItem.fromMap(Map<String, dynamic> map) {
    return CheckItem(
      id: map['id'] as String,
      title: map['title'] as String,
      isCompleted: map['isCompleted'] == 1 || map['isCompleted'] == true,
      completedAt: map['completedAt'] != null
          ? DateTime.tryParse(map['completedAt'] as String)
          : null,
      isVacationItem:
          map['isVacationItem'] == 1 || map['isVacationItem'] == true,
      photoPath: map['photoPath'] as String?,
      nfcTagId: map['nfcTagId'] as String?,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckItem &&
          runtimeType == other.runtimeType &&
          id == other.id &&
          title == other.title &&
          isCompleted == other.isCompleted &&
          completedAt == other.completedAt &&
          isVacationItem == other.isVacationItem &&
          photoPath == other.photoPath &&
          nfcTagId == other.nfcTagId;

  @override
  int get hashCode =>
      id.hashCode ^
      title.hashCode ^
      isCompleted.hashCode ^
      completedAt.hashCode ^
      isVacationItem.hashCode ^
      photoPath.hashCode ^
      nfcTagId.hashCode;
}

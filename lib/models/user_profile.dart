import 'package:cloud_firestore/cloud_firestore.dart';

/// Allowed skin depth values matching `firestore.rules`.
enum SkinTone {
  fair('fair'),
  light('light'),
  medium('medium'),
  tan('tan'),
  deep('deep');

  final String value;
  const SkinTone(this.value);

  static SkinTone? fromValue(Object? raw) {
    if (raw is! String) return null;
    for (final tone in values) {
      if (tone.value == raw) return tone;
    }
    return null;
  }
}

/// Allowed undertone values matching `firestore.rules`.
enum Undertone {
  warm('warm'),
  cool('cool'),
  neutral('neutral'),
  olive('olive');

  final String value;
  const Undertone(this.value);

  static Undertone? fromValue(Object? raw) {
    if (raw is! String) return null;
    for (final tone in values) {
      if (tone.value == raw) return tone;
    }
    return null;
  }
}

/// Allowed skin type values matching `firestore.rules`.
enum SkinType {
  oily('oily'),
  dry('dry'),
  combo('combo'),
  normal('normal');

  final String value;
  const SkinType(this.value);

  static SkinType? fromValue(Object? raw) {
    if (raw is! String) return null;
    for (final type in values) {
      if (type.value == raw) return type;
    }
    return null;
  }
}

/// Allowed eye shape values matching `firestore.rules`.
enum EyeShape {
  almond('almond'),
  hooded('hooded'),
  monolid('monolid'),
  round('round');

  final String value;
  const EyeShape(this.value);

  static EyeShape? fromValue(Object? raw) {
    if (raw is! String) return null;
    for (final shape in values) {
      if (shape.value == raw) return shape;
    }
    return null;
  }
}

/// Firestore document model for `users/{uid}`.
///
/// Mirrors `firestore.rules` strictly: clients may only set/update
/// [skinTone], [undertone], [skinType], [eyeShape], and [updatedAt].
/// [isPro], [planType], and [tryOnCount] are server-managed.
class UserProfile {
  final String uid;
  final SkinTone? skinTone;
  final Undertone? undertone;
  final SkinType? skinType;
  final EyeShape? eyeShape;
  final bool isPro;
  final String? planType;
  final int tryOnCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  const UserProfile({
    required this.uid,
    this.skinTone,
    this.undertone,
    this.skinType,
    this.eyeShape,
    this.isPro = false,
    this.planType,
    this.tryOnCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  bool get hasBeautyProfile =>
      skinTone != null && undertone != null && skinType != null;

  factory UserProfile.fromMap(String uid, Map<String, dynamic> data) {
    final created = data['createdAt'];
    final updated = data['updatedAt'];
    return UserProfile(
      uid: uid,
      skinTone: SkinTone.fromValue(data['skinTone']),
      undertone: Undertone.fromValue(data['undertone']),
      skinType: SkinType.fromValue(data['skinType']),
      eyeShape: EyeShape.fromValue(data['eyeShape']),
      isPro: data['isPro'] == true,
      planType: data['planType'] as String?,
      tryOnCount: (data['tryOnCount'] as num?)?.toInt() ?? 0,
      createdAt: created is Timestamp ? created.toDate() : null,
      updatedAt: updated is Timestamp ? updated.toDate() : null,
    );
  }

  factory UserProfile.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    return UserProfile.fromMap(doc.id, doc.data() ?? const {});
  }

  /// Payload for initial document creation.
  /// Enforces `isPro: false`, `planType: null`, `tryOnCount: 0` per `firestore.rules`.
  static Map<String, Object?> toCreateMap({
    SkinTone? skinTone,
    Undertone? undertone,
    SkinType? skinType,
    EyeShape? eyeShape,
  }) {
    return <String, Object?>{
      'skinTone': skinTone?.value,
      'undertone': undertone?.value,
      'skinType': skinType?.value,
      'eyeShape': eyeShape?.value,
      'isPro': false,
      'planType': null,
      'tryOnCount': 0,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  /// Payload for client profile updates.
  /// Includes only mutable fields allowed by `isValidUserUpdate` in `firestore.rules`.
  static Map<String, Object?> toUpdateMap({
    SkinTone? skinTone,
    Undertone? undertone,
    SkinType? skinType,
    EyeShape? eyeShape,
  }) {
    return <String, Object?>{
      if (skinTone != null) 'skinTone': skinTone.value,
      if (undertone != null) 'undertone': undertone.value,
      if (skinType != null) 'skinType': skinType.value,
      if (eyeShape != null) 'eyeShape': eyeShape.value,
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  UserProfile copyWith({
    SkinTone? skinTone,
    Undertone? undertone,
    SkinType? skinType,
    EyeShape? eyeShape,
    bool? isPro,
    String? planType,
    int? tryOnCount,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid,
      skinTone: skinTone ?? this.skinTone,
      undertone: undertone ?? this.undertone,
      skinType: skinType ?? this.skinType,
      eyeShape: eyeShape ?? this.eyeShape,
      isPro: isPro ?? this.isPro,
      planType: planType ?? this.planType,
      tryOnCount: tryOnCount ?? this.tryOnCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

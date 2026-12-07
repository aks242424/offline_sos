import 'package:material_ui/material_ui.dart';

class CustomTagEntry {
  final String name;
  final String value;
  final bool sendAsAlert;

  const CustomTagEntry({
    required this.name,
    required this.value,
    this.sendAsAlert = false,
  });

  CustomTagEntry copyWith({String? name, String? value, bool? sendAsAlert}) {
    return CustomTagEntry(
      name: name ?? this.name,
      value: value ?? this.value,
      sendAsAlert: sendAsAlert ?? this.sendAsAlert,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'value': value,
    'sendAsAlert': sendAsAlert,
  };

  factory CustomTagEntry.fromJson(Map<String, dynamic> json) => CustomTagEntry(
    name: json['name']?.toString() ?? '',
    value: json['value']?.toString() ?? '',
    sendAsAlert: json['sendAsAlert'] == true,
  );
}

class ExtraDetailEntry {
  final String label;
  final String value;

  const ExtraDetailEntry({required this.label, required this.value});

  Map<String, dynamic> toJson() => {'label': label, 'value': value};

  factory ExtraDetailEntry.fromJson(Map<String, dynamic> json) =>
      ExtraDetailEntry(
        label: json['label']?.toString() ?? '',
        value: json['value']?.toString() ?? '',
      );
}

class MeshTagItem {
  final String name;
  final String subtitle;
  final String? defaultValue;
  final IconData icon;
  final Color color;
  final bool isFixed;
  final bool isCustom;
  final bool isMedical;
  final bool isLocation;
  final bool sendAsAlert;
  final List<String> presetMessages;

  const MeshTagItem({
    required this.name,
    required this.subtitle,
    this.defaultValue,
    required this.icon,
    required this.color,
    this.isFixed = false,
    this.isCustom = false,
    this.isMedical = false,
    this.isLocation = false,
    this.sendAsAlert = false,
    this.presetMessages = const [],
  });

  MeshTagItem copyWith({
    String? name,
    String? subtitle,
    String? defaultValue,
    IconData? icon,
    Color? color,
    bool? isFixed,
    bool? isCustom,
    bool? isMedical,
    bool? isLocation,
    bool? sendAsAlert,
    List<String>? presetMessages,
  }) {
    return MeshTagItem(
      name: name ?? this.name,
      subtitle: subtitle ?? this.subtitle,
      defaultValue: defaultValue ?? this.defaultValue,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      isFixed: isFixed ?? this.isFixed,
      isCustom: isCustom ?? this.isCustom,
      isMedical: isMedical ?? this.isMedical,
      isLocation: isLocation ?? this.isLocation,
      sendAsAlert: sendAsAlert ?? this.sendAsAlert,
      presetMessages: presetMessages ?? this.presetMessages,
    );
  }
}

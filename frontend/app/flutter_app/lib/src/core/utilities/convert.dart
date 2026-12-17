import 'dart:convert';

import 'package:protobuf/protobuf.dart';

/// 字符串解析成Duration
Duration parseDuration(String s) {
  int hours = 0;
  int minutes = 0;
  int micros;
  List<String> parts = s.split(':');
  if (parts.length > 2) {
    hours = int.parse(parts[parts.length - 3]);
  }
  if (parts.length > 1) {
    minutes = int.parse(parts[parts.length - 2]);
  }
  micros = (double.parse(parts[parts.length - 1]) * 1000000).round();
  return Duration(hours: hours, minutes: minutes, microseconds: micros);
}

/// 字符串解析成Duration
Duration secondStringToDuration(String second) {
  if (second.isEmpty) {
    return const Duration();
  }

  var n = int.parse(second);
  return Duration(seconds: n);
}

/// 解析bool字符串
bool parseBool(String s) {
  if (s.isEmpty) {
    return false;
  }
  return bool.parse(s);
}

/// Protobuf转换成Map
Map protoToMap(GeneratedMessage msg) {
  return json.decode(json.encode(msg.toProto3Json()));
}

/// protojson 的 int64 一律编码为字符串（超过 JS 安全整数范围）。
/// 业务里用到的 ID/数量都远小于 2^53，统一转回 int 使用。
int parseInt64(Object? v) {
  if (v == null) return 0;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v) ?? 0;
  return 0;
}

/// 可空版本，用于"未设置"语义。
int? parseInt64OrNull(Object? v) {
  if (v == null) return null;
  if (v is int) return v;
  if (v is num) return v.toInt();
  if (v is String) return int.tryParse(v);
  return null;
}

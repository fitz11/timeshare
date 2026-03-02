// SPDX-License-Identifier: AGPL-3.0-or-later

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:timeshare/data/enums.dart';

class ShapeConverter implements JsonConverter<EventShape, String> {
  const ShapeConverter();

  static const _fromMap = {
    'circle': EventShape.circle,
    'square': EventShape.square,
    'rectangle': EventShape.square, // backward compatibility
    'diamond': EventShape.diamond,
    'triangle': EventShape.triangle,
  };

  @override
  EventShape fromJson(String json) => _fromMap[json] ?? EventShape.circle;

  @override
  String toJson(EventShape shape) => shape.name;
}

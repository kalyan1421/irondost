// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, unused_import, invalid_annotation_target, unnecessary_import

import 'package:json_annotation/json_annotation.dart';

import 'admin_due_dto.dart';

part 'admin_dues_page_dto.g.dart';

@JsonSerializable()
class AdminDuesPageDto {
  const AdminDuesPageDto({
    required this.items,
    required this.page,
    required this.pageSize,
    required this.total,
    required this.totalDuePaise,
  });

  factory AdminDuesPageDto.fromJson(Map<String, Object?> json) =>
      _$AdminDuesPageDtoFromJson(json);

  /// Oldest delivery first.
  final List<AdminDueDto> items;
  final num page;
  final num pageSize;

  /// Orders matching the filters.
  final num total;

  /// Money due on the orders matching the filters (waived ones excluded), in paise.
  final num totalDuePaise;

  Map<String, Object?> toJson() => _$AdminDuesPageDtoToJson(this);
}

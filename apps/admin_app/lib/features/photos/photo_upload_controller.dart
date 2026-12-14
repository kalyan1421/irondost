import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../data/api_client.dart';
import 'photo_picker.dart';

/// Which admin photo upload endpoint receives multipart uploads (`file` field).
enum PhotoUploadKind {
  intake('/v1/admin/uploads/intake-photos'),
  delivery('/v1/admin/uploads/delivery-photos');

  const PhotoUploadKind(this.endpointPath);

  final String endpointPath;
}

/// Upload lifecycle state for a single photo tile.
enum PhotoUploadStatus { uploading, uploaded, failed }

/// User-facing notice for non-tile picker issues.
enum PhotoNoticeKind { maxCount, tooLarge, pickFailed }

/// Immutable view of one photo slot in [PhotoUploadController].
@immutable
class PhotoSlotItem {
  const PhotoSlotItem({
    required this.id,
    required this.name,
    required this.status,
    this.bytes,
    this.localTempPath,
    this.progress,
    this.uploadedKey,
    this.remoteUrl,
    this.failure,
  });

  final String id;
  final String name;
  final Uint8List? bytes;
  final String? localTempPath;
  final PhotoUploadStatus status;
  final double? progress;
  final String? uploadedKey;
  final String? remoteUrl;
  final ApiFailure? failure;

  PhotoSlotItem copyWith({
    PhotoUploadStatus? status,
    double? progress,
    bool clearProgress = false,
    String? uploadedKey,
    String? remoteUrl,
    ApiFailure? failure,
    bool clearFailure = false,
    bool clearLocalTempPath = false,
  }) {
    return PhotoSlotItem(
      id: id,
      name: name,
      bytes: bytes,
      localTempPath: clearLocalTempPath ? null : localTempPath,
      status: status ?? this.status,
      progress: clearProgress ? null : (progress ?? this.progress),
      uploadedKey: uploadedKey ?? this.uploadedKey,
      remoteUrl: remoteUrl ?? this.remoteUrl,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }
}

/// Shared photo picker + immediate multipart uploader (`lib/features/photos/`).
///
/// Calls [Dio] directly with [FormData] (`file` field) so `onSendProgress` drives live tile progress
/// and retries construct a fresh [FormData] every time. Deletes local temp files right after upload.
class PhotoUploadController extends ChangeNotifier {
  PhotoUploadController({
    required this._dio,
    required this._picker,
    required this.kind,
    required this.maxPhotos,
    List<({String? key, String url})> initialSavedPhotos =
        const <({String? key, String url})>[],
  }) {
    for (final saved in initialSavedPhotos) {
      final key = saved.key?.trim();
      if (key == null || key.isEmpty) continue;
      if (_items.length >= maxPhotos) break;
      _items.add(
        PhotoSlotItem(
          id: 'saved_${_nextId++}',
          name: 'saved.webp',
          status: PhotoUploadStatus.uploaded,
          progress: 1.0,
          uploadedKey: key,
          remoteUrl: saved.url,
        ),
      );
    }
  }

  final Dio _dio;
  final PhotoPicker _picker;
  final PhotoUploadKind kind;
  final int maxPhotos;

  final List<PhotoSlotItem> _items = <PhotoSlotItem>[];
  final Map<String, CancelToken> _cancelTokens = <String, CancelToken>{};
  int _nextId = 0;
  bool _disposed = false;
  PhotoNoticeKind? _notice;

  List<PhotoSlotItem> get items => List<PhotoSlotItem>.unmodifiable(_items);

  PhotoNoticeKind? get notice => _notice;

  int get remainingSlots => (maxPhotos - _items.length).clamp(0, maxPhotos);

  bool get hasUploading =>
      _items.any((item) => item.status == PhotoUploadStatus.uploading);

  bool get hasFailed =>
      _items.any((item) => item.status == PhotoUploadStatus.failed);

  List<String> get uploadedKeys => <String>[
    for (final item in _items)
      if (item.status == PhotoUploadStatus.uploaded && item.uploadedKey != null)
        item.uploadedKey!,
  ];

  Future<void> pickAndUpload(PhotoPickSource source) async {
    if (_disposed) return;
    _notice = null;
    final room = remainingSlots;
    if (room <= 0) {
      _notice = PhotoNoticeKind.maxCount;
      notifyListeners();
      return;
    }

    List<PickedPhoto> chosen;
    try {
      chosen = await _picker.pick(source: source, limit: room);
    } on Object {
      if (_disposed) return;
      _notice = PhotoNoticeKind.pickFailed;
      notifyListeners();
      return;
    }

    if (_disposed || chosen.isEmpty) return;

    final currentRoom = remainingSlots;
    if (chosen.length > currentRoom) {
      _notice = PhotoNoticeKind.maxCount;
      for (final extra in chosen.skip(currentRoom)) {
        unawaited(deleteTempPhotoFile(extra.localTempPath));
      }
      chosen = chosen.take(currentRoom).toList();
    }

    final addedIds = <String>[];
    for (final photo in chosen) {
      if (photo.bytes.isEmpty || photo.bytes.length > maxPhotoUploadBytes) {
        _notice = PhotoNoticeKind.tooLarge;
        unawaited(deleteTempPhotoFile(photo.localTempPath));
        continue;
      }
      final id = 'p_${_nextId++}';
      _items.add(
        PhotoSlotItem(
          id: id,
          name: _sanitizeFilename(photo.name),
          bytes: photo.bytes,
          localTempPath: photo.localTempPath,
          status: PhotoUploadStatus.uploading,
          progress: 0.0,
        ),
      );
      addedIds.add(id);
    }

    notifyListeners();
    for (final id in addedIds) {
      unawaited(_uploadSlot(id));
    }
  }

  void retry(String id) {
    if (_disposed) return;
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final current = _items[index];
    if (current.status != PhotoUploadStatus.failed || current.bytes == null) {
      return;
    }
    _items[index] = current.copyWith(
      status: PhotoUploadStatus.uploading,
      progress: 0.0,
      clearFailure: true,
    );
    notifyListeners();
    unawaited(_uploadSlot(id));
  }

  void remove(String id) {
    if (_disposed) return;
    _cancelTokens.remove(id)?.cancel();
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    final removed = _items.removeAt(index);
    unawaited(deleteTempPhotoFile(removed.localTempPath));
    if (_notice == PhotoNoticeKind.maxCount && remainingSlots > 0) {
      _notice = null;
    }
    notifyListeners();
  }

  Future<void> _uploadSlot(String id) async {
    final initialIndex = _items.indexWhere((item) => item.id == id);
    if (initialIndex < 0) return;
    final slot = _items[initialIndex];
    final bytes = slot.bytes;
    if (bytes == null) return;

    final cancelToken = CancelToken();
    _cancelTokens[id] = cancelToken;

    final formData = FormData.fromMap(<String, Object?>{
      'file': MultipartFile.fromBytes(bytes, filename: slot.name),
    });

    try {
      final response = await _dio.post<Object?>(
        kind.endpointPath,
        data: formData,
        cancelToken: cancelToken,
        onSendProgress: (sent, total) {
          if (_disposed) return;
          final ratio = total > 0 ? (sent / total).clamp(0.0, 1.0) : null;
          _mutateSlot(id, (cur) => cur.copyWith(progress: ratio));
        },
      );
      _cancelTokens.remove(id);

      final raw = response.data;
      if (raw is! Map<Object?, Object?>) {
        throw DioException(
          requestOptions: response.requestOptions,
          response: response,
          type: DioExceptionType.badResponse,
        );
      }
      final json = <String, Object?>{
        for (final entry in raw.entries)
          if (entry.key is String) entry.key as String: entry.value,
      };
      final uploaded = IntakePhotoUploadDto.fromJson(json);

      final currentIndex = _items.indexWhere((item) => item.id == id);
      final tempPath = currentIndex >= 0
          ? _items[currentIndex].localTempPath
          : slot.localTempPath;
      await deleteTempPhotoFile(tempPath);

      if (_disposed) return;
      _mutateSlot(
        id,
        (cur) => cur.copyWith(
          status: PhotoUploadStatus.uploaded,
          progress: 1.0,
          uploadedKey: uploaded.key,
          remoteUrl: uploaded.url,
          clearFailure: true,
          clearLocalTempPath: true,
        ),
      );
    } on Object catch (error) {
      _cancelTokens.remove(id);
      if (_disposed) return;
      if (error is DioException && error.type == DioExceptionType.cancel) {
        return;
      }
      _mutateSlot(
        id,
        (cur) => cur.copyWith(
          status: PhotoUploadStatus.failed,
          failure: ApiFailure.from(error),
          clearProgress: true,
        ),
      );
    }
  }

  void _mutateSlot(String id, PhotoSlotItem Function(PhotoSlotItem) updater) {
    if (_disposed) return;
    final index = _items.indexWhere((item) => item.id == id);
    if (index < 0) return;
    _items[index] = updater(_items[index]);
    notifyListeners();
  }

  static String _sanitizeFilename(String raw) {
    final leaf = raw.split(RegExp(r'[/\\]')).last.trim();
    final safe = leaf.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return safe.isEmpty ? 'photo.jpg' : safe;
  }

  @override
  void dispose() {
    _disposed = true;
    for (final token in _cancelTokens.values) {
      token.cancel();
    }
    _cancelTokens.clear();
    for (final item in _items) {
      unawaited(deleteTempPhotoFile(item.localTempPath));
    }
    super.dispose();
  }
}

import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/api_client.dart';
import '../basket/basket.dart';
import '../realtime/realtime.dart';
import '../../l10n/l10n.dart';

abstract class IssueRepository {
  Future<IssuePageDto> list({String? orderId, int page = 1});
  Future<IssueDto> get(String id);
  Future<IssueDto> create(String orderId, CreateIssueDto body, String requestKey);
  Future<IssueDto> reply(String id, String body);
  Future<String> upload(Uint8List bytes, String name, {CancelToken? cancelToken, void Function(int, int)? onProgress});
}
class ApiIssueRepository implements IssueRepository {
  ApiIssueRepository(this.api, this.dio);
  final IronDostApi api;
  final Dio dio;
  @override
  Future<IssuePageDto> list({String? orderId, int page = 1}) => api.issues.customerIssuesControllerList(orderId: orderId, page: page);
  @override
  Future<IssueDto> get(String id) => api.issues.customerIssuesControllerGet(id: id);
  @override
  Future<IssueDto> create(String orderId, CreateIssueDto body, String requestKey) async {
    final response = await dio.post<Map<String, dynamic>>('/v1/orders/$orderId/issues', data: body.toJson(),
      options: Options(headers: {'Idempotency-Key': requestKey}));
    return IssueDto.fromJson(response.data!.cast<String, Object?>());
  }
  @override
  Future<IssueDto> reply(String id, String body) => api.issues.customerIssuesControllerMessage(id: id, body: IssueMessageBodyDto(body: body));
  @override
  Future<String> upload(Uint8List bytes, String name, {CancelToken? cancelToken, void Function(int, int)? onProgress}) async {
    final response = await dio.post<Map<String, dynamic>>('/v1/me/uploads/images', data: FormData.fromMap({'file': MultipartFile.fromBytes(bytes, filename: name)}),
      cancelToken: cancelToken, onSendProgress: onProgress);
    return response.data!['url'] as String;
  }
}
final issueRepositoryProvider = Provider<IssueRepository>((ref) => ApiIssueRepository(ref.watch(apiProvider), ref.watch(dioProvider)));
final issuesProvider = FutureProvider.autoDispose.family<IssuePageDto, ({String? orderId, int page})>((ref, q) => ref.watch(issueRepositoryProvider).list(orderId: q.orderId, page: q.page));
/// How often an open report is fetched again while the app is on screen.
const issuePollEvery = Duration(seconds: 20);

/// One report, kept fresh every [issuePollEvery] while the app is on screen. In the background it stops asking;
/// coming back fetches it at once.
final issueProvider = FutureProvider.autoDispose.family<IssueDto, String>((ref, id) {
  Timer? timer;
  ref.listen<bool>(appForegroundProvider, (was, now) {
    if (!now) {
      timer?.cancel();
      timer = null;
    } else if (was == false) {
      ref.invalidateSelf(); // catch up at once; the rebuild starts polling again
    } else {
      timer ??= Timer.periodic(issuePollEvery, (_) => ref.invalidateSelf());
    }
  }, fireImmediately: true);
  ref.onDispose(() => timer?.cancel());
  return ref.watch(issueRepositoryProvider).get(id);
});

abstract class IssuePhotoPicker {
  Future<List<XFile>> pick(int remaining);
  Future<List<XFile>> recover();
}
class GalleryIssuePhotoPicker implements IssuePhotoPicker {
  final picker = ImagePicker();
  @override
  Future<List<XFile>> pick(int remaining) async {
    if (remaining <= 0) return [];
    if (remaining == 1) {
      final file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 85, requestFullMetadata: false);
      return file == null ? [] : [file];
    }
    return picker.pickMultiImage(limit: remaining, maxWidth: 1600, imageQuality: 85, requestFullMetadata: false);
  }
  @override
  Future<List<XFile>> recover() async => (await picker.retrieveLostData()).files ?? [];
}
final issuePhotoPickerProvider = Provider<IssuePhotoPicker>((_) => GalleryIssuePhotoPicker());
// Recover Android picker results after activity recreation, without requesting any permission.
final issuePhotoRecoveryProvider = FutureProvider<void>((ref) async {
  try {
    final files = await ref.read(issuePhotoPickerProvider).recover();
    if (files.isNotEmpty) await ref.read(sharedPreferencesProvider).setStringList('issue.recoveredPhotos', files.map((f) => f.path).toList());
  } catch (_) { /* Photo selection is optional; not supported on every test/device platform. */ }
});
/// The problem types a customer can report, in the current language, in the order they are listed.
Map<IssueCategory, String> get issueCategories => {
  IssueCategory.valueLate: appStrings.issuesLateDelivery, IssueCategory.missedPickup: appStrings.issuesMissedPickup,
  IssueCategory.damaged: appStrings.issuesDamaged, IssueCategory.missingItem: appStrings.issuesMissing,
  IssueCategory.quality: appStrings.issuesQuality, IssueCategory.billing: appStrings.issuesBilling,
  IssueCategory.rider: appStrings.issuesPartner, IssueCategory.other: appStrings.issuesOther,
};
String issueStatusLabel(IssueStatus status) => switch (status) {
  IssueStatus.open => appStrings.issuesStatusOpen, IssueStatus.acknowledged => appStrings.issuesStatusSeen,
  IssueStatus.resolved => appStrings.issuesStatusResolved, IssueStatus.rejected => appStrings.issuesStatusRejected,
  _ => appStrings.issuesStatusUnknown,
};

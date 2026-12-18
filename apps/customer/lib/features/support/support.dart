import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../design/theme.dart';
import '../../design/widgets/id_button.dart';
import '../../design/widgets/id_sheet.dart';
import '../startup/startup.dart';
import '../../l10n/l10n.dart';

/// Opens a URL outside the app. Web links (WhatsApp, campaign pages) go to their own app or the browser.
final supportLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (_) => (uri) => launchUrl(uri, mode: uri.scheme == 'https' || uri.scheme == 'http' ? LaunchMode.externalApplication : LaunchMode.platformDefault),
);

class Support {
  const Support({required this.phone, this.email});
  final String phone;
  final String? email;
  /// Used until the app config arrives (Admin → Business settings is the source of truth). Once it has, a blank
  /// support email in the settings means no email option.
  static const fallbackPhone = '+917993434932';
  static const fallbackEmail = 'irondost5@gmail.com'; // l10n-ignore: email address
  static Support of(WidgetRef ref) {
    final config = ref.read(startupProvider).value?.config;
    if (config == null) return const Support(phone: fallbackPhone, email: fallbackEmail);
    return Support(phone: config.supportPhone ?? fallbackPhone, email: config.supportEmail);
  }

  static Future<void> dial(String phone, {required BuildContext context, Support? fallback}) => _open(Uri(scheme: 'tel', path: phone), context, fallback);
  static Future<void> mail(String address, {required BuildContext context, Support? fallback, String? orderNumber}) {
    // Prefills go to the support team, so they stay English whatever the app's language.
    final query = orderNumber == null ? null : {'subject': 'Help with order $orderNumber', 'body': 'Order: $orderNumber\n\nPlease describe the problem:\n'} // l10n-ignore: read by the support team
      .entries.map((e) => '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}').join('&');
    return _open(Uri(scheme: 'mailto', path: address, query: query), context, fallback);
  }

  /// A WhatsApp chat with [phone] (any Indian format), the message box already holding [message].
  static Uri whatsappUri(String phone, {String? message}) {
    var digits = phone.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits';
    if (digits.length == 11 && digits.startsWith('0')) digits = '91${digits.substring(1)}';
    // Spaces as %20: WhatsApp shows a form-encoded "+" literally.
    return Uri.parse('https://wa.me/$digits${message == null || message.isEmpty ? '' : '?text=${Uri.encodeComponent(message)}'}');
  }

  /// What the chat starts with: the order number to quote, or nothing in particular.
  static String whatsappMessage({String? orderNumber}) => orderNumber == null ? 'Hi IronDost, ' : 'Order $orderNumber: '; // l10n-ignore: read by the support team

  /// [message], when given, replaces the usual opening (the order number).
  static Future<void> whatsapp(String phone, {required BuildContext context, Support? fallback, String? orderNumber, String? message}) =>
      _open(whatsappUri(phone, message: message ?? whatsappMessage(orderNumber: orderNumber)), context, fallback);

  static Future<void> _open(Uri uri, BuildContext context, Support? fallback) async {
    var opened = false;
    try { opened = await ProviderScope.containerOf(context, listen: false).read(supportLauncherProvider)(uri); }
    catch (_) { /* Missing applications and platform failures share the same recoverable UI. */ }
    if (opened || !context.mounted) return;
    final l10n = context.l10n;
    await showIdSheet<void>(context, builder: (sheet) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
      Text(switch (uri.scheme) { 'tel' => l10n.supportNoPhoneApp, 'mailto' => l10n.supportNoEmailApp, _ => l10n.supportNoWhatsapp }, style: sheet.text.titleLg),
      const SizedBox(height: IdSpace.s3),
      Text(l10n.supportCopyHint),
      SelectableText(_contact(uri), style: sheet.text.bodyLg),
      IdButton.outline(label: l10n.supportCopyContact, onPressed: () async {
        await Clipboard.setData(ClipboardData(text: _contact(uri)));
        if (sheet.mounted) ScaffoldMessenger.of(sheet).showSnackBar(SnackBar(content: Text(l10n.supportContactCopied)));
      }),
      if (uri.scheme == 'tel' && fallback?.email != null) IdButton.text(label: l10n.supportEmailSupport, onPressed: () { Navigator.of(sheet).pop(); mail(fallback!.email!, context: context, fallback: fallback); }),
      if (uri.scheme != 'tel' && fallback != null) IdButton.text(label: l10n.supportCallSupport, onPressed: () { Navigator.of(sheet).pop(); dial(fallback.phone, context: context, fallback: fallback); }),
      IdButton.text(label: l10n.commonClose, onPressed: () => Navigator.of(sheet).pop()),
    ]));
  }

  /// The number or address to copy: wa.me links show the number.
  static String _contact(Uri uri) => uri.host == 'wa.me' ? '+${uri.pathSegments.firstOrNull ?? ''}' : uri.path; // l10n-ignore: phone number
}

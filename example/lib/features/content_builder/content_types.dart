import 'package:codecraft_qr/codecraft_qr.dart';

/// Entry of the "Choose QR Content" list.
class ContentTypeInfo {
  const ContentTypeInfo(this.type, this.title, this.subtitle);
  final QRContentType type;
  final String title;
  final String subtitle;
}

const List<ContentTypeInfo> kContentTypes = [
  ContentTypeInfo(QRContentType.url, 'Website / URL', 'Open a webpage'),
  ContentTypeInfo(QRContentType.wifi, 'Wi-Fi', 'Connect to a Wi-Fi network'),
  ContentTypeInfo(QRContentType.contact, 'Contact (vCard)', 'Share contact details'),
  ContentTypeInfo(QRContentType.upi, 'UPI Payment', 'Receive payments'),
  ContentTypeInfo(QRContentType.location, 'Location', 'Share a location on map'),
  ContentTypeInfo(QRContentType.event, 'Calendar Event', 'Add an event to calendar'),
  ContentTypeInfo(QRContentType.email, 'Email', 'Compose an email'),
  ContentTypeInfo(QRContentType.phone, 'Phone', 'Call a number'),
  ContentTypeInfo(QRContentType.sms, 'SMS', 'Send a text message'),
  ContentTypeInfo(QRContentType.whatsapp, 'WhatsApp', 'Start a WhatsApp chat'),
  ContentTypeInfo(QRContentType.deepLink, 'App Deep Link', 'Open a screen in an app'),
  ContentTypeInfo(QRContentType.text, 'Plain Text', 'Any text, with live preview'),
];

ContentTypeInfo infoFor(QRContentType t) =>
    kContentTypes.firstWhere((e) => e.type == t, orElse: () => kContentTypes.last);

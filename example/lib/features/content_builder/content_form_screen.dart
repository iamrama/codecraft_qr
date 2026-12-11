import 'package:codecraft_qr/codecraft_qr.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/app_state.dart';
import '../../app/create_flow.dart';
import '../../app/theme.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/gradient_button.dart';
import '../designer/designer_screen.dart';
import 'content_types.dart';

/// One field of a content form.
class _Field {
  const _Field(
    this.key,
    this.label, {
    this.hint,
    this.keyboard = TextInputType.text,
    this.maxLines = 1,
    this.required = false,
    this.obscure = false,
  });
  final String key;
  final String label;
  final String? hint;
  final TextInputType keyboard;
  final int maxLines;
  final bool required;
  final bool obscure;
}

/// Screen 3 – form for one content type (Wi-Fi shown in the design).
class ContentFormScreen extends StatefulWidget {
  const ContentFormScreen({super.key, required this.info});
  final ContentTypeInfo info;

  @override
  State<ContentFormScreen> createState() => _ContentFormScreenState();
}

class _ContentFormScreenState extends State<ContentFormScreen> {
  final Map<String, TextEditingController> _c = {};
  String? _error;
  bool _showPassword = false;
  bool _hidden = false;
  bool _allDay = false;
  QRWifiSecurity _security = QRWifiSecurity.wpa;
  DateTime _start = DateTime.now().add(const Duration(hours: 1));
  DateTime _end = DateTime.now().add(const Duration(hours: 2));

  List<_Field> get _fields => switch (widget.info.type) {
        QRContentType.url => const [
            _Field('url', 'Website address', hint: 'https://iamrama.co.in/', keyboard: TextInputType.url, required: true),
          ],
        QRContentType.wifi => const [
            _Field('ssid', 'Network Name (SSID)', hint: 'Home_WiFi', required: true),
            _Field('password', 'Password', obscure: true),
          ],
        QRContentType.contact => const [
            _Field('name', 'Full name', hint: 'Rama Krishnan', required: true),
            _Field('phone', 'Phone', hint: '+91 98765 43210', keyboard: TextInputType.phone),
            _Field('email', 'Email', hint: 'name@example.com', keyboard: TextInputType.emailAddress),
            _Field('org', 'Organization'),
            _Field('title', 'Job title'),
            _Field('address', 'Address', maxLines: 2),
            _Field('website', 'Website', keyboard: TextInputType.url),
          ],
        QRContentType.email => const [
            _Field('address', 'Email address', keyboard: TextInputType.emailAddress, required: true),
            _Field('subject', 'Subject'),
            _Field('body', 'Message', maxLines: 4),
          ],
        QRContentType.phone => const [
            _Field('number', 'Phone number', hint: '+91 98765 43210', keyboard: TextInputType.phone, required: true),
          ],
        QRContentType.sms => const [
            _Field('number', 'Phone number', keyboard: TextInputType.phone, required: true),
            _Field('message', 'Message', maxLines: 4),
          ],
        QRContentType.location => const [
            _Field('lat', 'Latitude', hint: '13.0827', keyboard: TextInputType.numberWithOptions(decimal: true, signed: true), required: true),
            _Field('lng', 'Longitude', hint: '80.2707', keyboard: TextInputType.numberWithOptions(decimal: true, signed: true), required: true),
            _Field('name', 'Place name (optional)'),
          ],
        QRContentType.event => const [
            _Field('title', 'Event title', required: true),
            _Field('location', 'Location'),
            _Field('description', 'Description', maxLines: 3),
          ],
        QRContentType.upi => const [
            _Field('upi', 'UPI ID', hint: 'name@bank', required: true),
            _Field('payee', 'Payee name'),
            _Field('amount', 'Amount (₹, optional)', keyboard: TextInputType.numberWithOptions(decimal: true)),
            _Field('note', 'Transaction note'),
          ],
        QRContentType.whatsapp => const [
            _Field('phone', 'Phone with country code', hint: '+91 98765 43210', keyboard: TextInputType.phone, required: true),
            _Field('message', 'Pre-filled message', maxLines: 3),
          ],
        QRContentType.deepLink => const [
            _Field('uri', 'Deep link', hint: 'myapp://product/42', keyboard: TextInputType.url, required: true),
          ],
        _ => const [_Field('text', 'Text', maxLines: 5, required: true)],
      };

  TextEditingController _ctl(String key) => _c.putIfAbsent(key, TextEditingController.new);
  String _v(String key) => _ctl(key).text.trim();

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  QRContent _build() {
    String? opt(String k) => _v(k).isEmpty ? null : _v(k);
    switch (widget.info.type) {
      case QRContentType.url:
        return QRContent.url(_v('url'));
      case QRContentType.wifi:
        return QRContent.wifi(
          ssid: _ctl('ssid').text,
          password: _ctl('password').text,
          security: _security,
          hidden: _hidden,
        );
      case QRContentType.contact:
        return QRContent.contact(
          name: _v('name'),
          phone: opt('phone'),
          email: opt('email'),
          organization: opt('org'),
          jobTitle: opt('title'),
          address: opt('address'),
          website: opt('website'),
        );
      case QRContentType.email:
        return QRContent.email(address: _v('address'), subject: opt('subject'), body: opt('body'));
      case QRContentType.phone:
        return QRContent.phone(_v('number'));
      case QRContentType.sms:
        return QRContent.sms(number: _v('number'), message: opt('message'));
      case QRContentType.location:
        final lat = double.tryParse(_v('lat'));
        final lng = double.tryParse(_v('lng'));
        if (lat == null || lng == null) {
          throw const QRException(QRErrorCode.invalidContent, 'Latitude and longitude must be numbers.');
        }
        return QRContent.location(latitude: lat, longitude: lng, name: opt('name'));
      case QRContentType.event:
        return QRContent.event(
          title: _v('title'),
          start: _start,
          end: _end,
          allDay: _allDay,
          location: opt('location'),
          description: opt('description'),
        );
      case QRContentType.upi:
        final amountText = _v('amount');
        double? amount;
        if (amountText.isNotEmpty) {
          amount = double.tryParse(amountText);
          if (amount == null) {
            throw const QRException(QRErrorCode.invalidContent, 'Amount must be a number.');
          }
        }
        return QRContent.upi(upiId: _v('upi'), payeeName: opt('payee'), amount: amount, note: opt('note'));
      case QRContentType.whatsapp:
        return QRContent.whatsapp(phone: _v('phone'), message: opt('message'));
      case QRContentType.deepLink:
        return QRContent.deepLink(_v('uri'));
      default:
        return QRContent.text(_ctl('text').text);
    }
  }

  void _continue() {
    FocusScope.of(context).unfocus();
    try {
      final content = _build();
      setState(() => _error = null);
      final flow = CreateFlow.fromContent(content, AppScope.read(context).defaultStyle);
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => DesignerScreen(flow: flow)));
    } on QRException catch (e) {
      setState(() => _error = e.message);
    }
  }

  Future<void> _pickDate(bool start) async {
    final initial = start ? _start : _end;
    final d = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    var result = DateTime(d.year, d.month, d.day, initial.hour, initial.minute);
    if (!_allDay) {
      final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
      if (t == null || !mounted) return;
      result = DateTime(d.year, d.month, d.day, t.hour, t.minute);
    }
    setState(() {
      if (start) {
        _start = result;
        if (_end.isBefore(_start)) _end = _start.add(const Duration(hours: 1));
      } else {
        _end = result;
      }
    });
  }

  String _fmt(DateTime d) {
    String two(int v) => v.toString().padLeft(2, '0');
    final date = '${d.year}-${two(d.month)}-${two(d.day)}';
    return _allDay ? date : '$date  ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final type = widget.info.type;
    final style = TypeStyle.of(type);
    return AppPage(
      title: '${style.label} QR',
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
        children: [
          const StepIndicator(current: 0),
          const SizedBox(height: 12),
          Row(children: [
            TypeIcon(type, size: 40),
            const SizedBox(width: 12),
            Expanded(child: Text(widget.info.subtitle, style: context.tt.bodySmall)),
          ]),
          const SizedBox(height: 18),
          for (final f in _fields) ...[
            Text(f.label, style: TextStyle(fontSize: 13, color: context.cSecondary)),
            const SizedBox(height: 6),
            TextField(
              controller: _ctl(f.key),
              keyboardType: f.keyboard,
              maxLines: f.obscure ? 1 : f.maxLines,
              obscureText: f.obscure && !_showPassword,
              autocorrect: !f.obscure,
              enableSuggestions: !f.obscure,
              inputFormatters: f.key == 'password' ? null : [LengthLimitingTextInputFormatter(2000)],
              decoration: InputDecoration(
                hintText: f.hint,
                suffixIcon: f.obscure
                    ? IconButton(
                        icon: Icon(_showPassword ? Icons.visibility_off_rounded : Icons.visibility_rounded),
                        onPressed: () => setState(() => _showPassword = !_showPassword),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 14),
          ],
          if (type == QRContentType.wifi) ...[
            Text('Security', style: TextStyle(fontSize: 13, color: context.cSecondary)),
            const SizedBox(height: 6),
            DropdownButtonFormField<QRWifiSecurity>(
              initialValue: _security,
              dropdownColor: context.cSurface,
              decoration: const InputDecoration(),
              items: const [
                DropdownMenuItem(value: QRWifiSecurity.wpa, child: Text('WPA/WPA2')),
                DropdownMenuItem(value: QRWifiSecurity.wpa3, child: Text('WPA3')),
                DropdownMenuItem(value: QRWifiSecurity.wep, child: Text('WEP')),
                DropdownMenuItem(value: QRWifiSecurity.none, child: Text('None (open network)')),
              ],
              onChanged: (v) => setState(() => _security = v ?? _security),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _hidden,
              activeColor: AppColors.primary,
              title: const Text('Hidden Network'),
              onChanged: (v) => setState(() => _hidden = v ?? false),
            ),
          ],
          if (type == QRContentType.event) ...[
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('All-day event'),
              value: _allDay,
              onChanged: (v) => setState(() => _allDay = v),
            ),
            _DateTile(label: 'Starts', value: _fmt(_start), onTap: () => _pickDate(true)),
            const SizedBox(height: 10),
            _DateTile(label: 'Ends', value: _fmt(_end), onTap: () => _pickDate(false)),
            const SizedBox(height: 14),
          ],
          if (type == QRContentType.upi)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                'UPI works only in India (INR). Check the payee name and ID in your payment app before paying.',
                style: context.tt.bodySmall,
              ),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 18),
                const SizedBox(width: 8),
                Expanded(child: Text(_error!, style: const TextStyle(color: AppColors.error, fontSize: 13))),
              ]),
            ),
          const SizedBox(height: 6),
          GradientButton(label: 'Continue', trailing: Icons.chevron_right_rounded, onPressed: _continue),
        ],
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.label, required this.value, required this.onTap});
  final String label;
  final String value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: InputDecorator(
          decoration: InputDecoration(labelText: label),
          child: Row(children: [
            Expanded(child: Text(value)),
            Icon(Icons.edit_calendar_rounded, color: context.cSecondary, size: 20),
          ]),
        ),
      );
}

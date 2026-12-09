import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/network/api_error.dart';
import '../../../core/theme/brand.dart';
import '../../../core/widgets/brand_widgets.dart';
import '../../../core/widgets/vr_responsive.dart';
import '../models/address_model.dart';
import '../providers/address_provider.dart';
import 'map_picker_screen.dart';

/// Add or edit an address. Pass [existing] to edit.
class AddressFormScreen extends ConsumerStatefulWidget {
  final AddressModel? existing;
  const AddressFormScreen({super.key, this.existing});

  @override
  ConsumerState<AddressFormScreen> createState() => _AddressFormScreenState();
}

class _AddressFormScreenState extends ConsumerState<AddressFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _phone;
  late final TextEditingController _line1;
  late final TextEditingController _line2;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _pincode;
  late String _type;
  late bool _isDefault;
  bool _saving = false;
  double? _latitude;
  double? _longitude;

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _name = TextEditingController(text: a?.name ?? '');
    _phone = TextEditingController(text: a?.phone ?? '');
    _line1 = TextEditingController(text: a?.addressLine1 ?? '');
    _line2 = TextEditingController(text: a?.addressLine2 ?? '');
    _city = TextEditingController(text: a?.city ?? '');
    _state = TextEditingController(text: a?.state ?? '');
    _pincode = TextEditingController(text: a?.pincode ?? '');
    _type = a?.type ?? 'HOME';
    _isDefault = a?.isDefault ?? false;
    _latitude = a?.latitude;
    _longitude = a?.longitude;
    if (!_isEdit) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openMapPicker();
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_name, _phone, _line1, _line2, _city, _state, _pincode]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _openMapPicker() async {
    final result = await Navigator.push<MapPickerResult>(
      context,
      MaterialPageRoute(builder: (_) => MapPickerScreen(initialLat: _latitude, initialLng: _longitude)),
    );
    if (result == null || !mounted) return;
    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      if (result.addressLine1 != null && result.addressLine1!.isNotEmpty) _line1.text = result.addressLine1!;
      if (result.addressLine2 != null && result.addressLine2!.isNotEmpty) _line2.text = result.addressLine2!;
      if (result.city != null && result.city!.isNotEmpty) _city.text = result.city!;
      if (result.state != null && result.state!.isNotEmpty) _state.text = result.state!;
      if (result.pincode != null && result.pincode!.isNotEmpty) _pincode.text = result.pincode!;
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latitude == null || _longitude == null) {
      showSnack(context, 'Set the delivery pin on the map so your delivery partner can find you.', error: true);
      await _openMapPicker();
      if (_latitude == null || _longitude == null) return;
    }
    final outside = ServiceArea.current?.problem(_latitude!, _longitude!, pincode: _pincode.text);
    if (outside != null) {
      await _notDeliverable(outside);
      return;
    }
    setState(() => _saving = true);
    final body = {
      'name': _name.text.trim(),
      'phone': _phone.text.trim(),
      'addressLine1': _line1.text.trim(),
      'addressLine2': _line2.text.trim(),
      'city': _city.text.trim(),
      'state': _state.text.trim(),
      'pincode': _pincode.text.trim(),
      'isDefault': _isDefault,
      'type': _type,
      if (_latitude != null) 'latitude': _latitude,
      if (_longitude != null) 'longitude': _longitude,
    };
    try {
      final notifier = ref.read(addressProvider.notifier);
      if (_isEdit) {
        await notifier.updateAddress(widget.existing!.id, body);
      } else {
        await notifier.create(body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showSnack(context, apiMessage(e, 'Could not save address. Try again.'), error: true);
      }
    }
  }

  Future<void> _notDeliverable(String message) => showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          icon: const Icon(Icons.location_off_outlined, color: Brand.danger, size: 32),
          title: const Text("We don't deliver here yet"),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d), child: const Text('OK')),
            FilledButton(
              onPressed: () {
                Navigator.pop(d);
                _openMapPicker();
              },
              child: const Text('Change pin'),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.vr;
    return Scaffold(
      backgroundColor: c.page,
      appBar: AppBar(title: Text(_isEdit ? 'Edit Address' : 'Add Address')),
      body: VrConstrained(
        maxWidth: 680,
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Container(
                margin: const EdgeInsets.only(bottom: 18),
                height: 52,
                child: OutlinedButton.icon(
                  icon: Icon(Icons.map_outlined, color: c.accentDeep),
                  label: Text(
                    _latitude != null ? 'Pin set — tap to change' : 'Set delivery pin on map (required)',
                    style: TextStyle(color: c.accentDeep, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: c.accentSoft,
                    side: BorderSide(color: c.accentLine),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: _openMapPicker,
                ),
              ),
              _field(_name, 'Full name', textCap: TextCapitalization.words),
              _field(
                _phone,
                'Phone number',
                keyboard: TextInputType.phone,
                maxLen: 10,
                digitsOnly: true,
                validator: (v) => (v == null || v.length != 10) ? 'Enter a 10-digit number' : null,
              ),
              _field(_line1, 'Address (house no, building, street)'),
              _field(_line2, 'Area, landmark (optional)', required: false),
              Row(children: [
                Expanded(child: _field(_city, 'City')),
                const SizedBox(width: 12),
                Expanded(child: _field(_state, 'State')),
              ]),
              _field(
                _pincode,
                'Pincode',
                keyboard: TextInputType.number,
                maxLen: 6,
                digitsOnly: true,
                validator: (v) => (v == null || v.length != 6) ? 'Enter a 6-digit pincode' : null,
              ),
              const SizedBox(height: 6),
              Text('Address type', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: c.ink)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: ['HOME', 'WORK', 'OTHER'].map((t) {
                  final sel = _type == t;
                  return ChoiceChip(
                    label: Text(t),
                    selected: sel,
                    selectedColor: c.accentTile,
                    labelStyle: TextStyle(color: sel ? c.accentDeep : c.inkSoft, fontWeight: sel ? FontWeight.w600 : FontWeight.w500),
                    side: BorderSide(color: sel ? c.accent : c.line),
                    onSelected: (_) => setState(() => _type = t),
                  );
                }).toList(),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                value: _isDefault,
                activeColor: c.accent,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text('Set as default address', style: TextStyle(fontSize: 14, color: c.ink)),
                onChanged: (v) => setState(() => _isDefault = v ?? false),
              ),
              const SizedBox(height: 16),
              GradientButton(
                label: _isEdit ? 'Save changes' : 'Save address',
                loading: _saving,
                onPressed: _saving ? null : _save,
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String label, {
    TextInputType? keyboard,
    int? maxLen,
    bool digitsOnly = false,
    bool required = true,
    TextCapitalization textCap = TextCapitalization.none,
    String? Function(String?)? validator,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: ctrl,
        keyboardType: keyboard,
        maxLength: maxLen,
        textCapitalization: textCap,
        inputFormatters: digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(labelText: label, counterText: ''),
        validator: validator ?? (required ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null : null),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/app_config/app_config.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/network/api_error.dart';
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
    // New address: start on the map so every address gets an exact delivery pin.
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
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLat: _latitude,
          initialLng: _longitude,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      _latitude = result.latitude;
      _longitude = result.longitude;
      if (result.addressLine1 != null && result.addressLine1!.isNotEmpty) {
        _line1.text = result.addressLine1!;
      }
      if (result.addressLine2 != null && result.addressLine2!.isNotEmpty) {
        _line2.text = result.addressLine2!;
      }
      if (result.city != null && result.city!.isNotEmpty) {
        _city.text = result.city!;
      }
      if (result.state != null && result.state!.isNotEmpty) {
        _state.text = result.state!;
      }
      if (result.pincode != null && result.pincode!.isNotEmpty) {
        _pincode.text = result.pincode!;
      }
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latitude == null || _longitude == null) {
      // The pin is what the delivery partner navigates to: it's required.
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Set the delivery pin on the map so your delivery partner can find you.')));
      await _openMapPicker();
      if (_latitude == null || _longitude == null) return;
    }
    // Only addresses we deliver to can be saved (the server checks this too).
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(apiMessage(e, 'Could not save address. Try again.'))),
        );
      }
    }
  }

  Future<void> _notDeliverable(String message) => showDialog<void>(
        context: context,
        builder: (d) => AlertDialog(
          icon: const Icon(Icons.location_off_outlined, color: Color(0xFFDC2626), size: 32),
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
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        title: Text(_isEdit ? 'Edit Address' : 'Add Address',
            style: const TextStyle(color: AppColors.textDark, fontSize: 18)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Map picker button ──
            Container(
              margin: const EdgeInsets.only(bottom: 16),
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                icon: Icon(Icons.map_outlined, color: AppColors.primary),
                label: Text(
                  _latitude != null ? 'Pin set — tap to change' : 'Set delivery pin on map (required)',
                  style: TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _openMapPicker,
              ),
            ),
            _field(_name, 'Full name', textCap: TextCapitalization.words),
            _field(_phone, 'Phone number',
                keyboard: TextInputType.phone,
                maxLen: 10,
                digitsOnly: true,
                validator: (v) =>
                    (v == null || v.length != 10) ? 'Enter a 10-digit number' : null),
            _field(_line1, 'Address (house no, building, street)'),
            _field(_line2, 'Area, landmark (optional)', required: false),
            Row(
              children: [
                Expanded(child: _field(_city, 'City')),
                const SizedBox(width: 12),
                Expanded(child: _field(_state, 'State')),
              ],
            ),
            _field(_pincode, 'Pincode',
                keyboard: TextInputType.number,
                maxLen: 6,
                digitsOnly: true,
                validator: (v) =>
                    (v == null || v.length != 6) ? 'Enter a 6-digit pincode' : null),
            const SizedBox(height: 8),
            const Text('Address type',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['HOME', 'WORK', 'OTHER'].map((t) {
                final sel = _type == t;
                return ChoiceChip(
                  label: Text(t),
                  selected: sel,
                  selectedColor: AppColors.primary.withValues(alpha: 0.2),
                  onSelected: (_) => setState(() => _type = t),
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            CheckboxListTile(
              value: _isDefault,
              activeColor: AppColors.primary,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Set as default address',
                  style: TextStyle(fontSize: 14)),
              onChanged: (v) => setState(() => _isDefault = v ?? false),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.black))
                    : Text(_isEdit ? 'Save changes' : 'Save address',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(
    TextEditingController c,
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
        controller: c,
        keyboardType: keyboard,
        maxLength: maxLen,
        textCapitalization: textCap,
        inputFormatters: digitsOnly ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(
          labelText: label,
          counterText: '',
          filled: true,
          fillColor: Colors.white,
        ),
        validator: validator ??
            (required
                ? (v) => (v == null || v.trim().isEmpty) ? 'Required' : null
                : null),
      ),
    );
  }
}

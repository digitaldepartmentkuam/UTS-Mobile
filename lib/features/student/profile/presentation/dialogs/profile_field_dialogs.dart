part of '../profile_detail_screens.dart';

const _profileDialogSurface = Color(0xFFFAF9F6);

class _FieldEditDialog extends StatefulWidget {
  const _FieldEditDialog({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.fieldLabel,
    required this.initialValue,
    required this.onSave,
    this.validator,
    this.keyboardType,
    this.capitalization = TextCapitalization.none,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String fieldLabel;
  final String initialValue;
  final String? Function(String value)? validator;
  final Future<String?> Function(String value) onSave;
  final TextInputType? keyboardType;
  final TextCapitalization capitalization;

  @override
  State<_FieldEditDialog> createState() => _FieldEditDialogState();
}

class _FieldEditDialogState extends State<_FieldEditDialog> {
  late final TextEditingController _controller;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final validation = widget.validator?.call(_controller.text);
    if (validation != null) {
      setState(() => _error = validation);
      return;
    }
    setState(() {
      _error = null;
      _saving = true;
    });
    final saveError = await widget.onSave(_controller.text);
    if (!mounted) return;
    if (saveError != null) {
      setState(() {
        _saving = false;
        _error = saveError;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: widget.icon,
    title: widget.title,
    subtitle: widget.subtitle,
    saving: _saving,
    content: TextField(
      controller: _controller,
      autofocus: true,
      enabled: !_saving,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.capitalization,
      decoration: InputDecoration(
        labelText: widget.fieldLabel,
        errorText: _error,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
      ),
      onSubmitted: (_) => _submit(),
    ),
    onConfirm: _submit,
  );
}

class _CenteredProfileDialog extends StatelessWidget {
  const _CenteredProfileDialog({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.content,
    required this.onConfirm,
    this.leadingAction,
    this.confirmLabel,
    this.saving = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget content;
  final VoidCallback onConfirm;
  final Widget? leadingAction;
  final String? confirmLabel;
  final bool saving;

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final l10n = context.l10n;
    return Dialog(
      backgroundColor: _profileDialogSurface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      insetPadding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboard),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12,
                height: 1.4,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            content,
            const SizedBox(height: 18),
            Row(
              children: [
                ?leadingAction,
                const Spacer(),
                TextButton(
                  onPressed: saving ? null : () => Navigator.of(context).pop(),
                  child: Text(l10n.studentUiCancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: saving ? null : onConfirm,
                  child: saving
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(confirmLabel ?? l10n.studentUiSave),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RelativeEditDialog extends StatefulWidget {
  const _RelativeEditDialog({
    required this.initialKind,
    required this.initialName,
    required this.initialContact,
    required this.canDelete,
    required this.onSave,
    this.onDelete,
  });

  final String initialKind;
  final String initialName;
  final String initialContact;
  final bool canDelete;
  final Future<String?> Function(String kind, String name, String? contact)
  onSave;
  final Future<String?> Function()? onDelete;

  @override
  State<_RelativeEditDialog> createState() => _RelativeEditDialogState();
}

class _RelativeEditDialogState extends State<_RelativeEditDialog> {
  Map<String, String> get _kinds =>
      Map<String, String>.of(relativeKindLabels(context.l10n))
        ..putIfAbsent(widget.initialKind, () => widget.initialKind);
  late String _kind;
  late final TextEditingController _name;
  late final TextEditingController _contact;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _kind = widget.initialKind;
    _name = TextEditingController(text: widget.initialName);
    _contact = TextEditingController(text: widget.initialContact);
  }

  @override
  void dispose() {
    _name.dispose();
    _contact.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.l10n.studentUiEnterFullName);
      return;
    }
    await _run(
      () => widget.onSave(
        _kind,
        name,
        _contact.text.trim().isEmpty ? null : _contact.text.trim(),
      ),
    );
  }

  Future<void> _delete() async {
    final action = widget.onDelete;
    if (action == null) return;
    await _run(action);
  }

  Future<void> _run(Future<String?> Function() action) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await action();
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _CenteredProfileDialog(
      icon: Icons.person_outline_rounded,
      title: widget.canDelete
          ? l10n.studentUiContactPerson
          : l10n.studentUiNewContactPerson,
      subtitle: l10n.studentUiContactPersonHint,
      saving: _saving,
      onConfirm: _submit,
      leadingAction: widget.canDelete
          ? TextButton(
              onPressed: _saving ? null : _delete,
              child: Text(
                l10n.studentUiDelete,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            )
          : null,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _kind,
            isExpanded: true,
            decoration: InputDecoration(
              labelText: l10n.studentUiRelationship,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            items: [
              for (final entry in _kinds.entries)
                DropdownMenuItem(value: entry.key, child: Text(entry.value)),
            ],
            onChanged: _saving
                ? null
                : (value) {
                    if (value != null) setState(() => _kind = value);
                  },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            enabled: !_saving,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: l10n.studentUiFullName,
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _contact,
            enabled: !_saving,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: l10n.studentUiContactMethod,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MaskedValueDialog extends StatefulWidget {
  const _MaskedValueDialog({
    required this.title,
    required this.subtitle,
    required this.hasValue,
    required this.clearLabel,
    required this.onSave,
  });

  final String title;
  final String subtitle;
  final bool hasValue;
  final String clearLabel;
  final Future<String?> Function(String? value, bool clear) onSave;

  @override
  State<_MaskedValueDialog> createState() => _MaskedValueDialogState();
}

class _MaskedValueDialogState extends State<_MaskedValueDialog> {
  final _controller = TextEditingController();
  bool _clear = false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(
      _clear || text.isEmpty ? null : text,
      _clear,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => _CenteredProfileDialog(
    icon: Icons.pin_outlined,
    title: widget.title,
    subtitle: widget.subtitle,
    saving: _saving,
    onConfirm: _submit,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          enabled: !_saving && !_clear,
          decoration: InputDecoration(
            labelText: widget.title,
            errorText: _error,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onSubmitted: (_) => _submit(),
        ),
        if (widget.hasValue)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(widget.clearLabel),
            value: _clear,
            onChanged: _saving
                ? null
                : (value) => setState(() => _clear = value ?? false),
          ),
      ],
    ),
  );
}

class _ChoiceEditDialog extends StatefulWidget {
  const _ChoiceEditDialog({
    required this.title,
    required this.current,
    required this.options,
    required this.onSave,
  });

  final String title;
  final String? current;
  final Map<String, String> options;
  final Future<String?> Function(String? value) onSave;

  @override
  State<_ChoiceEditDialog> createState() => _ChoiceEditDialogState();
}

class _ChoiceEditDialogState extends State<_ChoiceEditDialog> {
  late String? _value;
  late final Map<String, String> _options;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _options = Map<String, String>.of(widget.options);
    final current = widget.current;
    if (current != null) _options.putIfAbsent(current, () => current);
    _value = current;
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(_value);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _CenteredProfileDialog(
      icon: Icons.edit_outlined,
      title: widget.title,
      subtitle: l10n.studentUiOptionalChoiceHint,
      saving: _saving,
      onConfirm: _submit,
      content: DropdownButtonFormField<String?>(
        initialValue: _value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: widget.title,
          errorText: _error,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        items: [
          DropdownMenuItem<String?>(
            value: null,
            child: Text(l10n.studentUiUnspecified),
          ),
          for (final entry in _options.entries)
            DropdownMenuItem<String?>(
              value: entry.key,
              child: Text(entry.value, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _saving ? null : (value) => setState(() => _value = value),
      ),
    );
  }
}

class _DateEditDialog extends StatefulWidget {
  const _DateEditDialog({
    required this.title,
    required this.value,
    required this.lastDate,
    required this.onSave,
  });

  final String title;
  final DateTime? value;
  final DateTime lastDate;
  final Future<String?> Function(DateTime? value) onSave;

  @override
  State<_DateEditDialog> createState() => _DateEditDialogState();
}

class _DateEditDialogState extends State<_DateEditDialog> {
  late DateTime? _value;
  String? _error;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
  }

  Future<void> _pick() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _value ?? DateTime(2005, 1, 1),
      firstDate: DateTime(1950),
      lastDate: widget.lastDate,
    );
    if (picked != null) setState(() => _value = picked);
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(_value);
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _CenteredProfileDialog(
      icon: Icons.calendar_today_outlined,
      title: widget.title,
      subtitle: l10n.studentUiDateClearHint,
      saving: _saving,
      onConfirm: _submit,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          OutlinedButton.icon(
            onPressed: _saving ? null : _pick,
            icon: const Icon(Icons.calendar_today_outlined, size: 18),
            label: Text(
              _value == null
                  ? l10n.studentUiChooseDate
                  : _dateFormat(context).format(_value!),
            ),
          ),
          if (_value != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _saving ? null : () => setState(() => _value = null),
                child: Text(l10n.studentUiRemoveDate),
              ),
            ),
          if (_error != null)
            Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
  }
}

class _IinEditDialog extends StatefulWidget {
  const _IinEditDialog({
    required this.hasIin,
    required this.masked,
    required this.onSave,
  });

  final bool hasIin;
  final String? masked;
  final Future<String?> Function(String? iin, bool clear) onSave;

  @override
  State<_IinEditDialog> createState() => _IinEditDialogState();
}

class _IinEditDialogState extends State<_IinEditDialog> {
  final _controller = TextEditingController();
  bool _clear = false;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final digits = _controller.text.replaceAll(RegExp(r'[\s-]'), '');
    if (!_clear && digits.isNotEmpty && !_iinDigits.hasMatch(digits)) {
      setState(() => _error = context.l10n.studentUiIinLength);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final error = await widget.onSave(
      _clear || digits.isEmpty ? null : digits,
      _clear,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _CenteredProfileDialog(
      icon: Icons.pin_outlined,
      title: l10n.studentUiIin,
      subtitle: widget.hasIin
          ? l10n.studentUiExistingNumber(widget.masked ?? l10n.studentUiNumber)
          : l10n.studentUiIinEmptyHint,
      saving: _saving,
      onConfirm: _submit,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            enabled: !_saving && !_clear,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: l10n.studentUiIin,
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onSubmitted: (_) => _submit(),
          ),
          if (widget.hasIin)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.studentUiDeleteIin),
              value: _clear,
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _clear = value ?? false),
            ),
        ],
      ),
    );
  }
}

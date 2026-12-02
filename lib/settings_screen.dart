import 'package:flutter/material.dart';

import 'api.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.api,
    required this.user,
    required this.onSignOut,
    required this.onProfileUpdated,
    required this.onThemeChanged,
  });

  final TrackFlowApi api;
  final TrackFlowUser user;
  final Future<void> Function() onSignOut;
  final ValueChanged<TrackFlowUser> onProfileUpdated;
  final ValueChanged<ThemeMode> onThemeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late TrackFlowUser _user = widget.user;
  Map<String, dynamic> _settings = {};
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final response = await widget.api.settings();
      if (!mounted) return;
      setState(() {
        _settings = response['settings'] as Map<String, dynamic>;
        _loading = false;
        _error = null;
      });
      _user = TrackFlowUser.fromJson(response['user'] as Map<String, dynamic>);
      widget.onProfileUpdated(_user);
      widget.onThemeChanged(_themeMode(_settings['theme'] as String?));
    } on TrackFlowApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  ThemeMode _themeMode(String? value) => switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  Future<void> _updateSetting(String key, dynamic value) async {
    if (widget.api.isReadOnlyOffline) return;
    final old = _settings[key];
    setState(() => _settings[key] = value);
    try {
      final response = await widget.api.saveSettings({key: value});
      if (!mounted) return;
      setState(() => _settings = response['settings'] as Map<String, dynamic>);
      if (key == 'theme') widget.onThemeChanged(_themeMode(value as String));
    } on TrackFlowApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _settings[key] = old;
        _error = error.message;
      });
    }
  }

  void _message(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _editProfile() async {
    if (widget.api.isReadOnlyOffline) return;
    final updated = await Navigator.of(context).push<TrackFlowUser>(
      MaterialPageRoute(
        builder: (_) => _ProfileEditPage(api: widget.api, user: _user),
      ),
    );
    if (updated != null && mounted) {
      setState(() => _user = updated);
      widget.onProfileUpdated(updated);
      _message('Account details saved.');
    }
  }

  Future<void> _changePassword() async {
    if (widget.api.isReadOnlyOffline) return;
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _ChangePasswordPage(api: widget.api)),
    );
    if (changed == true && mounted) _message('Password updated.');
  }

  Future<void> _deleteAccount() async {
    if (widget.api.isReadOnlyOffline) return;
    final passwordController = TextEditingController();
    final password = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
                'This permanently deletes your account and its financial data.'),
            const SizedBox(height: 12),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current password'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, passwordController.text),
              child: const Text('Delete account')),
        ],
      ),
    );
    passwordController.dispose();
    if (password == null || password.isEmpty) return;
    try {
      await widget.api.deleteAccount(password);
      await widget.onSignOut();
    } on TrackFlowApiException catch (error) {
      _message(error.message);
    }
  }

  Future<void> _sessions() async {
    if (widget.api.isReadOnlyOffline) return;
    try {
      final sessions = await widget.api.sessions();
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Active login sessions'),
          content: SizedBox(
            width: 360,
            child: sessions.isEmpty
                ? const Text('No active sessions were found.')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final item in sessions)
                        ListTile(
                          leading: const Icon(Icons.devices_rounded),
                          title: const Text('TrackFlow session'),
                          subtitle: Text(
                              'Expires ${DateTime.fromMillisecondsSinceEpoch((item['expiresAt'] as num).toInt()).toLocal()}'),
                        )
                    ],
                  ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'))
          ],
        ),
      );
    } on TrackFlowApiException catch (error) {
      _message(error.message);
    }
  }

  Future<void> _feedback() async {
    if (widget.api.isReadOnlyOffline) return;
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => _FeedbackPage(api: widget.api)),
    );
    if (result == true && mounted) _message('Thanks for your feedback.');
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 19, 18, 100),
      children: [
        if (widget.api.isOffline) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: mint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              widget.api.localOnly
                  ? 'Local-only: your profile and preferences stay on this device.'
                  : 'Offline: showing saved settings. Connect to sync changes.',
              style: TextStyle(color: greenDark, fontSize: 12),
            ),
          ),
          const SizedBox(height: 14),
        ],
        const Eyebrow('MAKE TRACKFLOW YOURS'),
        const SizedBox(height: 8),
        const Text('Profile & settings',
            style: TextStyle(
                color: ink, fontSize: 25, fontWeight: FontWeight.w800)),
        const SizedBox(height: 5),
        const Text('Account, privacy, and app preferences.',
            style: TextStyle(color: muted, fontSize: 12)),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: const TextStyle(color: expenseColor)),
        ],
        const SizedBox(height: 16),
        SurfaceCard(
          child: Row(
            children: [
              CircleAvatar(
                radius: 25,
                backgroundColor: mint,
                foregroundImage: _user.profilePicture == null
                    ? null
                    : NetworkImage(_user.profilePicture!),
                child:
                    const Icon(Icons.person_outline_rounded, color: greenDark),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_user.fullName,
                        style: const TextStyle(
                            color: ink, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text('${_user.username} · ${_user.email}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 11)),
                  ],
                ),
              ),
              IconButton(
                  tooltip: 'Edit account information',
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_outlined)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _group(widget.api.localOnly ? 'LOCAL PROFILE' : 'ACCOUNT & SECURITY', [
          _entry(Icons.person_outline, 'Account information',
              subtitle: widget.api.localOnly
                  ? 'Edit the profile stored on this device'
                  : 'Name, username, email, phone, profile photo',
              onTap: _editProfile),
          if (!widget.api.localOnly) ...[
            _entry(Icons.lock_outline, 'Change password',
                subtitle: 'Confirm your current password first',
                onTap: _changePassword,
                requiresOnline: true),
            _entry(Icons.devices_outlined, 'Active login sessions',
                subtitle: 'Review session expiry',
                onTap: _sessions,
                requiresOnline: true),
          ],
          _entry(Icons.privacy_tip_outlined, 'Privacy information',
              onTap: () => _openArticle('Privacy Policy', _privacyText)),
          _entry(Icons.logout_rounded,
              widget.api.localOnly ? 'Sign out of this device' : 'Log out',
              onTap: widget.onSignOut),
          if (!widget.api.localOnly) ...[
            _entry(Icons.delete_outline, 'Delete account',
                color: expenseColor,
                onTap: _deleteAccount,
                requiresOnline: true),
          ],
        ]),
        const SizedBox(height: 12),
        _group('NOTIFICATIONS', [
          _toggle('Transaction notifications', 'transactionNotifications'),
          _toggle('Income notifications', 'incomeNotifications'),
          _toggle('Expense notifications', 'expenseNotifications'),
          _toggle('Budget reminders', 'budgetReminders'),
          _toggle('Monthly financial summaries', 'monthlySummaries'),
          _toggle('Security notifications', 'securityNotifications'),
        ]),
        const SizedBox(height: 12),
        _group('APPEARANCE', [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'light', label: Text('Light')),
                ButtonSegment(value: 'dark', label: Text('Dark')),
                ButtonSegment(value: 'system', label: Text('System')),
              ],
              selected: {_settings['theme'] as String? ?? 'system'},
              onSelectionChanged: widget.api.isReadOnlyOffline
                  ? null
                  : (selected) => _updateSetting('theme', selected.first),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        _group('HELP & SUPPORT', [
          _entry(Icons.quiz_outlined, 'Frequently asked questions',
              onTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const _FaqPage()))),
          _entry(Icons.description_outlined, 'Terms and conditions',
              onTap: () => _openArticle('Terms and Conditions', _termsText)),
          _entry(Icons.shield_outlined, 'Privacy policy',
              onTap: () => _openArticle('Privacy Policy', _privacyText)),
          if (!widget.api.localOnly) ...[
            _entry(Icons.mail_outline, 'Contact and support',
                subtitle: 'support@trackflow.app · Send feedback',
                onTap: _feedback,
                requiresOnline: true),
            _entry(Icons.rate_review_outlined, 'Submit feedback',
                onTap: _feedback, requiresOnline: true),
          ],
        ]),
        const SizedBox(height: 10),
        const Text(
          'TrackFlow is a manual money tracker, not a bank or financial adviser. Never store card PINs, CVVs, or banking passwords here.',
          textAlign: TextAlign.center,
          style: TextStyle(color: muted, fontSize: 10, height: 1.5),
        ),
      ],
    );
  }

  Widget _group(String title, List<Widget> children) => SurfaceCard(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 5),
              child: Text(title,
                  style: const TextStyle(
                      color: muted,
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w700)),
            ),
            ...children,
          ],
        ),
      );

  Widget _entry(IconData icon, String title,
          {String? subtitle,
          Color color = ink,
          bool requiresOnline = false,
          required VoidCallback onTap}) =>
      ListTile(
        dense: true,
        leading: Icon(icon, color: color, size: 19),
        title: Text(title, style: TextStyle(color: color, fontSize: 12)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle,
                style: const TextStyle(color: muted, fontSize: 10)),
        trailing: const Icon(Icons.chevron_right, size: 18, color: muted),
        onTap: widget.api.isReadOnlyOffline && requiresOnline ? null : onTap,
      );

  Widget _toggle(String title, String key) => SwitchListTile(
        dense: true,
        title: Text(title, style: const TextStyle(color: ink, fontSize: 12)),
        value: _settings[key] as bool? ?? true,
        onChanged: widget.api.isReadOnlyOffline
            ? null
            : (value) => _updateSetting(key, value),
        activeThumbColor: green,
      );

  void _openArticle(String title, String text) {
    Navigator.push<void>(
        context,
        MaterialPageRoute(
            builder: (_) => _ArticlePage(title: title, text: text)));
  }
}

class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key, required this.api});
  final TrackFlowApi api;

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  List<dynamic> _items = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final response = await widget.api.notifications();
      if (mounted) {
        setState(() {
          _items = response['notifications'] as List<dynamic>;
          _loading = false;
          _error = null;
        });
      }
    } on TrackFlowApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _markAll() async {
    if (widget.api.isReadOnlyOffline) return;
    try {
      await widget.api.markAllNotificationsRead();
      await _load();
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  Future<void> _delete(int? id) async {
    if (widget.api.isReadOnlyOffline) return;
    try {
      await widget.api.deleteNotification(id);
      await _load();
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Notifications'),
          actions: [
            TextButton(
                onPressed: widget.api.isReadOnlyOffline ? null : _markAll,
                child: const Text('Mark all read')),
            IconButton(
                tooltip: 'Clear all',
                onPressed:
                    widget.api.isReadOnlyOffline ? null : () => _delete(null),
                icon: const Icon(Icons.delete_sweep_outlined)),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(child: Text(_error!))
                : Column(
                    children: [
                      if (widget.api.isOffline)
                        const Padding(
                          padding: EdgeInsets.all(12),
                          child: Text(
                            'Notifications are stored on this device.',
                            style: TextStyle(color: greenDark, fontSize: 12),
                          ),
                        ),
                      Expanded(
                        child: _items.isEmpty
                            ? const Center(child: Text('You’re all caught up.'))
                            : ListView.separated(
                                padding: const EdgeInsets.all(14),
                                itemCount: _items.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  final item =
                                      _items[index] as Map<String, dynamic>;
                                  final id = item['id'] as int;
                                  return SurfaceCard(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 5),
                                    child: ListTile(
                                      leading: Icon(
                                        (item['isRead'] as int) == 1
                                            ? Icons.notifications_none
                                            : Icons
                                                .notifications_active_outlined,
                                        color: green,
                                      ),
                                      title: Text(item['title'] as String,
                                          style: const TextStyle(
                                              color: ink,
                                              fontWeight: FontWeight.w700)),
                                      subtitle: Text(
                                          '${item['message']}\n${item['createdAt']}',
                                          style: const TextStyle(
                                              color: muted, fontSize: 11)),
                                      isThreeLine: true,
                                      trailing: widget.api.isReadOnlyOffline
                                          ? null
                                          : IconButton(
                                              tooltip: 'Delete notification',
                                              onPressed: () => _delete(id),
                                              icon: const Icon(Icons.close,
                                                  size: 18),
                                            ),
                                      onTap: widget.api.isReadOnlyOffline ||
                                              (item['isRead'] as int) == 1
                                          ? null
                                          : () async {
                                              try {
                                                await widget.api
                                                    .markNotificationRead(id);
                                                await _load();
                                              } on TrackFlowApiException catch (error) {
                                                if (mounted) {
                                                  setState(() =>
                                                      _error = error.message);
                                                }
                                              }
                                            },
                                    ),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
      );
}

class _ProfileEditPage extends StatefulWidget {
  const _ProfileEditPage({required this.api, required this.user});
  final TrackFlowApi api;
  final TrackFlowUser user;

  @override
  State<_ProfileEditPage> createState() => _ProfileEditPageState();
}

class _ProfileEditPageState extends State<_ProfileEditPage> {
  final _key = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.user.fullName);
  late final _username = TextEditingController(text: widget.user.username);
  late final _email = TextEditingController(text: widget.user.email);
  late final _phone = TextEditingController(text: widget.user.phone);
  late final _picture =
      TextEditingController(text: widget.user.profilePicture ?? '');
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _email.dispose();
    _phone.dispose();
    _picture.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final user = await widget.api.saveProfile({
        'fullName': _name.text.trim(),
        'username': _username.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'profilePicture':
            _picture.text.trim().isEmpty ? null : _picture.text.trim(),
      });
      if (mounted) Navigator.pop(context, user);
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Account information')),
        body: Form(
          key: _key,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              _field(_name, 'Full name',
                  validator: (v) => v == null || v.trim().length < 2
                      ? 'Enter your name.'
                      : null),
              _field(_username, 'Username',
                  validator: (v) =>
                      v == null || !RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(v)
                          ? 'Use 3–24 letters, numbers, or underscores.'
                          : null),
              _field(_email, 'Email address',
                  validator: (v) => v == null ||
                          !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(v)
                      ? 'Enter a valid email address.'
                      : null),
              _field(_phone, 'Phone number',
                  keyboard: TextInputType.phone,
                  validator: (v) => v == null || v.trim().length < 7
                      ? 'Enter a valid phone number.'
                      : null),
              _field(_picture, 'Profile picture HTTPS URL (optional)',
                  validator: (v) =>
                      v != null && v.isNotEmpty && !v.startsWith('https://')
                          ? 'Use an HTTPS image URL.'
                          : null),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: expenseColor)),
              const SizedBox(height: 14),
              FilledButton(
                  onPressed: _busy ? null : _save,
                  child: Text(_busy ? 'Saving…' : 'Save changes')),
            ],
          ),
        ),
      );

  Widget _field(TextEditingController controller, String label,
          {TextInputType? keyboard, String? Function(String?)? validator}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: TextFormField(
          controller: controller,
          keyboardType: keyboard,
          validator: validator,
          decoration: InputDecoration(labelText: label),
        ),
      );
}

class _ChangePasswordPage extends StatefulWidget {
  const _ChangePasswordPage({required this.api});
  final TrackFlowApi api;

  @override
  State<_ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<_ChangePasswordPage> {
  final _key = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _visible = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_key.currentState!.validate()) return;
    if (_password.text != _confirm.text) {
      setState(() => _error = 'New passwords do not match.');
      return;
    }
    try {
      await widget.api.changePassword(_current.text, _password.text);
      if (mounted) Navigator.pop(context, true);
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Change password')),
        body: Form(
          key: _key,
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              for (final field in [
                (_current, 'Current password'),
                (_password, 'New password'),
                (_confirm, 'Confirm new password')
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: field.$1,
                    obscureText: !_visible,
                    validator: (value) => value == null ||
                            (field.$1 == _current
                                ? value.isEmpty
                                : value.length < 8)
                        ? field.$1 == _current
                            ? 'Enter your current password.'
                            : 'Use at least 8 characters.'
                        : null,
                    decoration: InputDecoration(
                      labelText: field.$2,
                      suffixIcon: IconButton(
                        icon: Icon(_visible
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined),
                        onPressed: () => setState(() => _visible = !_visible),
                      ),
                    ),
                  ),
                ),
              if (_error != null)
                Text(_error!, style: const TextStyle(color: expenseColor)),
              const SizedBox(height: 12),
              FilledButton(
                  onPressed: _save, child: const Text('Save password')),
            ],
          ),
        ),
      );
}

class _FaqPage extends StatelessWidget {
  const _FaqPage();

  static const _faqs = [
    (
      'What is TrackFlow?',
      'TrackFlow helps you manually track income, expenses, wallets, and spending patterns.'
    ),
    (
      'How do I add income?',
      'Use Add transaction, select Income, enter the amount and details, then save.'
    ),
    (
      'How do I record an expense?',
      'Use Add transaction, select Expense, and choose its category and wallet.'
    ),
    (
      'How can I add a bank card?',
      'Open Cards, choose Add wallet, and select Debit card or Credit card. TrackFlow stores only the last four digits.'
    ),
    (
      'How do I check my remaining balance?',
      'Your Overview shows the combined balance of your tracked wallets.'
    ),
    (
      'How can I view transaction history?',
      'Open Transactions to search and filter your saved activity.'
    ),
    (
      'How do I change my password?',
      'Open Profile, choose Change password, and confirm your current password.'
    ),
    (
      'How can I reset my password?',
      'Use Forgot password on the sign-in page and follow the verification steps.'
    ),
    (
      'How do I delete a transaction?',
      'Open Transactions and use the transaction menu to delete it.'
    ),
    (
      'Is my financial information secure?',
      'Passwords are hashed and finance records are scoped to your account. Do not enter real card credentials.'
    ),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Frequently asked questions')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final faq in _faqs)
              Card(
                color: Colors.white,
                child: ExpansionTile(
                  title: Text(faq.$1,
                      style: const TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w600)),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Text(faq.$2,
                        style: const TextStyle(
                            color: muted, fontSize: 12, height: 1.5))
                  ],
                ),
              ),
          ],
        ),
      );
}

class _ArticlePage extends StatelessWidget {
  const _ArticlePage({required this.title, required this.text});
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(text,
                style: const TextStyle(color: ink, height: 1.7, fontSize: 13)),
          ],
        ),
      );
}

class _FeedbackPage extends StatefulWidget {
  const _FeedbackPage({required this.api});
  final TrackFlowApi api;

  @override
  State<_FeedbackPage> createState() => _FeedbackPageState();
}

class _FeedbackPageState extends State<_FeedbackPage> {
  final _controller = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_controller.text.trim().length < 5) {
      setState(() => _error = 'Please enter at least five characters.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.api.submitFeedback(_controller.text.trim());
      if (mounted) Navigator.pop(context, true);
    } on TrackFlowApiException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Contact and support')),
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text(
                'Contact support@trackflow.app or send us feedback below.',
                style: TextStyle(color: muted, fontSize: 12)),
            const SizedBox(height: 14),
            TextField(
              controller: _controller,
              maxLines: 7,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Your feedback',
                hintText: 'Tell us how we can improve TrackFlow.',
                alignLabelWithHint: true,
              ),
            ),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: expenseColor)),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(_busy ? 'Sending…' : 'Submit feedback')),
          ],
        ),
      );
}

const _termsText = '''Introduction
TrackFlow is a personal finance tracking application. By using it, you agree to these terms.

User Responsibilities
You are responsible for keeping your sign-in credentials private and for the accuracy of the information you enter.

Account Registration
Provide accurate account information and protect your password. One account is for your personal use.

Acceptable Use
Do not misuse the service, attempt unauthorized access, or submit unlawful content.

Financial Information Disclaimer
TrackFlow is a manual tracking tool, not a bank, payment service, or financial adviser. Figures depend on information you enter and are not financial advice.

Privacy and Data Protection
Your account and finance records are stored for your account and are not shared with other users. See the Privacy Policy for details.

Account Termination
You may delete your account from Profile settings. Account deletion removes associated data.

Changes to Terms and Conditions
These terms may be updated as the application evolves. Continued use after an update means you accept the revised terms.''';

const _privacyText = '''Information collected
TrackFlow stores account details such as your name, username, email and phone, plus the wallets, transactions, preferences, notifications, and feedback you choose to enter.

How information is used
Your information provides account access, wallet and transaction tracking, reports, settings, and support.

Data security
Passwords are stored as scrypt hashes. Session tokens are stored as hashes. Requests and financial records are restricted to the authenticated account. Never enter card PINs, CVVs, banking passwords, or full card numbers.

User privacy rights
You can review and update profile details and preferences in Profile settings.

Account deletion and data removal
You can request account deletion from Profile settings after confirming your password. Account-associated records are deleted.''';

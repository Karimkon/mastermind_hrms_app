import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/admin_provider.dart';
import '../../core/services/text_safe.dart';

class UsersScreen extends ConsumerStatefulWidget {
  const UsersScreen({super.key});

  @override
  ConsumerState<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends ConsumerState<UsersScreen> {
  final _searchCtrl = TextEditingController();
  String _roleFilter = 'all';

  String get _paramsKey {
    final parts = <String>[];
    if (_roleFilter != 'all') parts.add('role=$_roleFilter');
    if (_searchCtrl.text.isNotEmpty) parts.add('search=${_searchCtrl.text}');
    return parts.join('&');
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(adminUsersProvider(_paramsKey));

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // A Wrap, not a Row. The Spacer below made this look safe: it
          // absorbs leftover width, but when the children already exceed the
          // screen there is no leftover, the Spacer collapses, and the Row
          // overflows - which is what painted the striped bars on Attendance.
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: MediaQuery.sizeOf(context).width < 560
                    ? MediaQuery.sizeOf(context).width - 48
                    : 240,
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    hintText: 'Search users...',
                    prefixIcon: Icon(Icons.search, size: 18, color: AppColors.textSecondary),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              DropdownButton<String>(
                value: _roleFilter,
                underline: const SizedBox(),
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Roles')),
                  DropdownMenuItem(value: 'super-admin', child: Text('Super Admin')),
                  DropdownMenuItem(value: 'hr-admin', child: Text('HR Admin')),
                  DropdownMenuItem(value: 'payroll-officer', child: Text('Payroll Officer')),
                  DropdownMenuItem(value: 'recruiter', child: Text('Recruiter')),
                  DropdownMenuItem(value: 'manager', child: Text('Manager')),
                  DropdownMenuItem(value: 'employee', child: Text('Employee')),
                  DropdownMenuItem(value: 'client', child: Text('Client')),
                ],
                onChanged: (v) => setState(() => _roleFilter = v ?? 'all'),
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddUserDialog(context),
                icon: const Icon(Icons.person_add_rounded, size: 16),
                label: const Text('Add User'),
              ),
            ],
          ),
          const SizedBox(height: 20),
          usersAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(48), child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (users) {
              if (users.isEmpty) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(60),
                    child: Column(
                      children: [
                        Icon(Icons.manage_accounts_rounded, size: 48, color: AppColors.textMuted),
                        SizedBox(height: 12),
                        Text('No users found', style: TextStyle(color: AppColors.textMuted, fontSize: 15)),
                      ],
                    ),
                  ),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  children: [
                    _TableHeader(),
                    ...users.map((u) => _UserRow(user: u)),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showAddUserDialog(BuildContext context) {
    showDialog(context: context, builder: (_) => _AddUserDialog(ref: ref));
  }
}

class _TableHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.only(topLeft: Radius.circular(12), topRight: Radius.circular(12)),
      ),
      child: const Row(
        children: [
          Expanded(flex: 2, child: _H('User')),
          Expanded(flex: 2, child: _H('Email')),
          Expanded(child: _H('Role')),
          Expanded(child: _H('Status')),
          Expanded(child: _H('Joined')),
          SizedBox(width: 60),
        ],
      ),
    );
  }
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12, color: AppColors.textSecondary));
  }
}

/// A row that can actually do something.
///
/// Was a StatelessWidget whose menu called an empty closure, so Edit, Reset
/// Password and Deactivate all did nothing while looking like real buttons.
class _UserRow extends ConsumerWidget {
  final Map<String, dynamic> user;
  const _UserRow({required this.user});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final roles = (user['roles'] as List? ?? []).join(', ');
    final status = user['status'] as String? ?? 'active';
    final name = user['name'] as String? ?? '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(flex: 2, child: Row(
            children: [
              CircleAvatar(radius: 16, backgroundColor: AppColors.infoLight, child: Text(initial(name), style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.bold))),
              const SizedBox(width: 10),
              Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13), overflow: TextOverflow.ellipsis)),
            ],
          )),
          Expanded(flex: 2, child: Text(user['email'] as String? ?? '', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary), overflow: TextOverflow.ellipsis)),
          Expanded(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: AppColors.infoLight, borderRadius: BorderRadius.circular(12)),
            child: Text(roles, style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w600), overflow: TextOverflow.ellipsis),
          )),
          Expanded(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: status == 'active' ? AppColors.successLight : AppColors.errorLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(capitalise(status),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: status == 'active' ? AppColors.success : AppColors.error)),
          )),
          Expanded(child: Text(user['created_at'] as String? ?? '-', style: const TextStyle(fontSize: 12, color: AppColors.textMuted))),
          // This menu used to be decoration: onSelected was an empty
          // closure, so Edit, Reset Password and Deactivate all did nothing
          // at all while looking exactly like working buttons.
          SizedBox(width: 60, child: PopupMenuButton<String>(
            onSelected: (action) => _onAction(context, ref, user, action),
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'edit', child: Text('Edit')),
              const PopupMenuItem(value: 'reset', child: Text('Reset Password')),
              PopupMenuItem(
                value: 'status',
                child: Text(status == 'active' ? 'Deactivate' : 'Reactivate'),
              ),
            ],
            child: const Icon(Icons.more_vert_rounded, color: AppColors.textSecondary, size: 18),
          )),
        ],
      ),
    );
  }

  void _onAction(BuildContext context, WidgetRef ref, Map<String, dynamic> user, String action) {
    if (user['id'] is! int) return;

    switch (action) {
      case 'edit':
        showDialog(context: context, builder: (_) => _EditUserDialog(user: user));
        break;
      case 'reset':
        showDialog(context: context, builder: (_) => _ResetPasswordDialog(user: user));
        break;
      case 'status':
        _confirmStatusChange(context, ref, user);
        break;
    }
  }

  /// Deactivating somebody's login is asked about first.
  ///
  /// It stops them signing in, and on a phone this menu item sits a few
  /// millimetres from Edit.
  Future<void> _confirmStatusChange(
      BuildContext context, WidgetRef ref, Map<String, dynamic> user) async {
    final active = (user['status'] as String? ?? 'active') == 'active';
    final name = user['name'] as String? ?? 'this user';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(active ? 'Deactivate $name?' : 'Reactivate $name?'),
        content: Text(active
            ? '$name will no longer be able to sign in. Their records stay exactly as they are, and you can turn this back on at any time.'
            : '$name will be able to sign in again.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: active
                ? ElevatedButton.styleFrom(backgroundColor: AppColors.error)
                : null,
            child: Text(active ? 'Deactivate' : 'Reactivate'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final ok = await ref
        .read(adminActionsProvider.notifier)
        .setUserStatus(user['id'] as int, active ? 'inactive' : 'active');

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? (active ? '$name can no longer sign in.' : '$name can sign in again.')
          : 'That could not be saved. Please try again.'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
    ));

    if (ok) ref.invalidate(adminUsersProvider);
  }
}

/// Editing a user: the same fields the browser edits.
class _EditUserDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> user;
  const _EditUserDialog({required this.user});

  @override
  ConsumerState<_EditUserDialog> createState() => _EditUserDialogState();
}

class _EditUserDialogState extends ConsumerState<_EditUserDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late String _role;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.user['name'] as String? ?? '');
    _emailCtrl = TextEditingController(text: widget.user['email'] as String? ?? '');
    final roles = widget.user['roles'] as List? ?? [];
    _role = roles.isNotEmpty ? roles.first.toString() : 'employee';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit User', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _emailCtrl,
                decoration: const InputDecoration(labelText: 'Email'),
                validator: (v) => v?.trim().isEmpty == true ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _roleChoices.containsKey(_role) ? _role : 'employee',
                decoration: const InputDecoration(labelText: 'Role'),
                items: _roleChoices.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _role = v ?? 'employee'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Save Changes'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final ok = await ref.read(adminActionsProvider.notifier).updateUser(
      widget.user['id'] as int,
      {
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'role': _role,
      },
    );

    if (!mounted) return;

    setState(() => _loading = false);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'User updated' : 'That could not be saved. Please try again.'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
    ));

    if (ok) ref.invalidate(adminUsersProvider);
  }
}

/// Setting a login password for somebody else.
class _ResetPasswordDialog extends ConsumerStatefulWidget {
  final Map<String, dynamic> user;
  const _ResetPasswordDialog({required this.user});

  @override
  ConsumerState<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends ConsumerState<_ResetPasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() {
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user['name'] as String? ?? 'this user';

    return AlertDialog(
      title: const Text('Reset Password', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Set a new password for $name. They will be signed out everywhere, and you will need to tell them what it is.',
                style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _passCtrl,
                obscureText: _obscure,
                decoration: InputDecoration(
                  labelText: 'New password',
                  suffixIcon: IconButton(
                    icon: Icon(_obscure
                        ? Icons.visibility_rounded
                        : Icons.visibility_off_rounded),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                validator: (v) => (v?.length ?? 0) < 8 ? 'At least 8 characters' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmCtrl,
                obscureText: _obscure,
                decoration: const InputDecoration(labelText: 'Type it again'),
                validator: (v) => v != _passCtrl.text ? 'The two do not match' : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _submit,
          child: _loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Text('Set Password'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _loading = true);

    final ok = await ref
        .read(adminActionsProvider.notifier)
        .resetUserPassword(widget.user['id'] as int, _passCtrl.text);

    if (!mounted) return;

    setState(() => _loading = false);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok
          ? 'Password set. Their other sessions were signed out.'
          : 'That could not be saved. Please try again.'),
      backgroundColor: ok ? AppColors.success : AppColors.error,
    ));
  }
}

/// The roles a user may hold, as the browser lists them.
const Map<String, String> _roleChoices = {
  'super-admin': 'Super Admin',
  'hr-admin': 'HR Admin',
  'md': 'Managing Director',
  'payroll-officer': 'Payroll Officer',
  'recruiter': 'Recruiter',
  'manager': 'Manager',
  'account-manager': 'Account Manager',
  'field-supervisor': 'Field Supervisor',
  'auditor': 'Auditor',
  'quality-manager': 'Quality Manager',
  'ehs-officer': 'EHS Officer',
  'employee': 'Employee',
  'client': 'Client',
  'driver': 'Driver',
};

class _AddUserDialog extends ConsumerStatefulWidget {
  final WidgetRef ref;
  const _AddUserDialog({required this.ref});

  @override
  ConsumerState<_AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends ConsumerState<_AddUserDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  String _role = 'employee';
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add User', style: TextStyle(fontWeight: FontWeight.w800)),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(controller: _nameCtrl, decoration: const InputDecoration(labelText: 'Full Name'), validator: (v) => v?.isEmpty == true ? 'Required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _emailCtrl, decoration: const InputDecoration(labelText: 'Email'), validator: (v) => v?.isEmpty == true ? 'Required' : null),
              const SizedBox(height: 12),
              TextFormField(controller: _passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password'), validator: (v) => v?.isEmpty == true ? 'Required' : null),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'super-admin', child: Text('Super Admin')),
                  DropdownMenuItem(value: 'hr-admin', child: Text('HR Admin')),
                  DropdownMenuItem(value: 'payroll-officer', child: Text('Payroll Officer')),
                  DropdownMenuItem(value: 'recruiter', child: Text('Recruiter')),
                  DropdownMenuItem(value: 'manager', child: Text('Manager')),
                  DropdownMenuItem(value: 'employee', child: Text('Employee')),
                  DropdownMenuItem(value: 'client', child: Text('Client')),
                ],
                onChanged: (v) => setState(() => _role = v ?? 'employee'),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(
          onPressed: _loading ? null : _submit,
          child: _loading ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('Create User'),
        ),
      ],
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final ok = await widget.ref.read(adminActionsProvider.notifier).createUser({
      'name': _nameCtrl.text,
      'email': _emailCtrl.text,
      'password': _passCtrl.text,
      'password_confirmation': _passCtrl.text,
      'role': _role,
    });
    if (mounted) {
      Navigator.pop(context);
      if (ok) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User created'), backgroundColor: AppColors.success));
        widget.ref.invalidate(adminUsersProvider);
      }
    }
  }
}

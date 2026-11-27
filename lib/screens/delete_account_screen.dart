import 'package:flutter/material.dart';

import '../db/database_helper.dart';
import '../models/user.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';


class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordCtrl = TextEditingController();

  User? _user;
  int _moviesCount = 0;
  bool _understand = false;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final user = await AuthService.currentUser();
    if (user == null) return;
    final count = await DatabaseHelper.instance.countMovies(user.id!);
    if (!mounted) return;
    setState(() {
      _user = user;
      _moviesCount = count;
    });
  }

  Future<void> _delete() async {
    if (!_formKey.currentState!.validate()) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent, size: 40),
        title: const Text('Ви впевнені?'),
        content: const Text('Цю дію неможливо скасувати.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Ні'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Так, видалити'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _loading = true);
    final error = await AuthService.deleteAccount(_passwordCtrl.text);
    if (!mounted) return;
    setState(() => _loading = false);

    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Обліковий запис видалено')),
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Видалення акаунту')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.person_remove, size: 80, color: Colors.redAccent),
              const SizedBox(height: 16),
              Text(
                _user == null ? '' : 'Акаунт: ${_user!.username}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              Card(
                color: const Color(0x33F44336),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    'Буде остаточно видалено ваш обліковий запис і всі записи '
                    '($_moviesCount шт.) разом із постерами. '
                    'Відновити дані буде неможливо.',
                    style: const TextStyle(height: 1.4),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _passwordCtrl,
                obscureText: true,
                maxLength: 30,
                decoration: const InputDecoration(
                  labelText: 'Введіть пароль для підтвердження',
                  counterText: '',
                  prefixIcon: Icon(Icons.lock_outline),
                ),
                validator: (v) =>
                    (v == null || v.isEmpty) ? 'Введіть пароль' : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _understand,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Я розумію, що дані буде втрачено'),
                onChanged: (v) => setState(() => _understand = v ?? false),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: (!_understand || _loading) ? null : _delete,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: const Icon(Icons.delete_forever),
                label: const Text('Видалити обліковий запис'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

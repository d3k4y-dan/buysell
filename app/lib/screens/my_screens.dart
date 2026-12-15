import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models.dart';
import '../session.dart';
import '../widgets.dart';
import 'auth_screen.dart';

class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: PagedView<Listing>(
        key: ValueKey(session.revision),
        grid: true,
        emptyText: 'Tap the heart on an item to save it.',
        load: session.api.favorites,
        itemBuilder: (context, item, reload) => ListingCard(item, onChanged: reload),
      ),
    );
  }
}

class MyListingsScreen extends StatelessWidget {
  const MyListingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.watch<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('My items')),
      body: PagedView<Listing>(
        key: ValueKey(session.revision),
        grid: true,
        emptyText: 'You have not listed anything yet.',
        load: session.api.myListings,
        itemBuilder: (context, item, reload) => ListingCard(item, onChanged: reload),
      ),
    );
  }
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _form = GlobalKey<FormState>();
  late final _user = context.read<Session>().user!;
  late final _name = TextEditingController(text: _user.fullName);
  late final _phone = TextEditingController(text: _user.phone);
  late final _city = TextEditingController(text: _user.city);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _city.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Narrow(
        child: Form(
          key: _form,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Text(_user.email, textAlign: TextAlign.center),
            const SizedBox(height: 24),
            TextFormField(
                controller: _name,
                validator: requiredRule,
                decoration: const InputDecoration(labelText: 'Full name')),
            const SizedBox(height: 14),
            TextFormField(
                controller: _phone,
                validator: phoneRule,
                decoration: const InputDecoration(labelText: 'Phone')),
            const SizedBox(height: 14),
            TextFormField(controller: _city, decoration: const InputDecoration(labelText: 'City')),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                final ok = await guard(
                    context,
                    () => session.updateProfile({
                          'fullName': _name.text.trim(),
                          'phone': _phone.text.trim(),
                          'city': _city.text.trim(),
                        }));
                if (ok && context.mounted) showMessage(context, 'Profile saved');
              },
              child: const Text('Save profile'),
            ),
            const Divider(height: 48),
            const Center(child: ThemePicker()),
            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: session.logout,
              icon: const Icon(Icons.logout),
              label: const Text('Sign out'),
            ),
          ]),
        ),
      ),
    );
  }
}

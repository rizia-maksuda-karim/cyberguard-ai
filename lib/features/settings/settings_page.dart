import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/backend.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../auth/auth_cubit.dart';
import '../auth/login_register_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(gradient: AppColors.bgGradient),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: BlocBuilder<AuthCubit, AuthState>(
            builder: (context, state) {
              final name = state.name.isEmpty ? 'Demo User' : state.name;
              final email =
                  state.email.isEmpty ? 'demo@cyberguard.ai' : state.email;
              final initial = name.characters.first.toUpperCase();

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                children: [
                  const Text(
                    'Settings',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SectionCard(
                    child: Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            gradient: AppColors.accentGradient,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                email,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const _BlockedIps(),
                  const SizedBox(height: 24),
                  SizedBox(
                    height: 52,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.red,
                        side: const BorderSide(color: AppColors.red),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text(
                        'Logout',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: () async {
                        final nav = Navigator.of(context);
                        await context.read<AuthCubit>().logout();
                        nav.pushAndRemoveUntil(
                          MaterialPageRoute(
                            builder: (_) => const LoginRegisterPage(),
                          ),
                          (_) => false,
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// List of blocked addresses with an unblock button.
class _BlockedIps extends StatelessWidget {
  const _BlockedIps();

  void _open(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.card,
      builder: (_) => const SafeArea(child: _BlockedList()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton.icon(
        icon: const Icon(Icons.block_rounded),
        label: const Text('Blocked IP addresses'),
        onPressed: () => _open(context),
      ),
    );
  }
}

class _BlockedList extends StatefulWidget {
  const _BlockedList();

  @override
  State<_BlockedList> createState() => _BlockedListState();
}

class _BlockedListState extends State<_BlockedList> {
  late Future<List<String>> _ips = Backend.instance.blockedIps();

  Future<void> _unblock(String ip) async {
    try {
      await Backend.instance.unblockIp(ip);
    } catch (e) {
      debugPrint(backendError(e));
    }
    if (mounted) setState(() => _ips = Backend.instance.blockedIps());
  }

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(color: AppColors.textPrimary);
    return FutureBuilder<List<String>>(
      future: _ips,
      builder: (context, snapshot) {
        final ips = snapshot.data;
        if (ips == null || ips.isEmpty) {
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              snapshot.hasError
                  ? backendError(snapshot.error!)
                  : ips == null
                      ? 'Loading...'
                      : 'No blocked IP addresses',
              style: style,
            ),
          );
        }
        return ListView(
          shrinkWrap: true,
          children: [
            for (final ip in ips)
              ListTile(
                title: Text(ip, style: style),
                trailing: TextButton(
                  onPressed: () => _unblock(ip),
                  child: const Text('Unblock'),
                ),
              ),
          ],
        );
      },
    );
  }
}

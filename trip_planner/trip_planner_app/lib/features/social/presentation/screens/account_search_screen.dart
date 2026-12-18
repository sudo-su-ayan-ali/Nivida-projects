import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/services/social_profile_service.dart';
import 'public_profile_screen.dart';

/// Instagram-style Account Search screen to discover creators & yatris.
class AccountSearchScreen extends StatefulWidget {
  const AccountSearchScreen({super.key});

  @override
  State<AccountSearchScreen> createState() => _AccountSearchScreenState();
}

class _AccountSearchScreenState extends State<AccountSearchScreen> {
  final _searchCtrl = TextEditingController();
  List<PublicCreatorProfile> _results = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _runSearch('');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch(String query) async {
    setState(() => _isLoading = true);
    final items = await SocialProfileService.searchAccounts(query);
    if (!mounted) return;
    setState(() {
      _results = items;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text(
          'Discover Accounts',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: _runSearch,
              decoration: InputDecoration(
                hintText: 'Search @username or name...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _searchCtrl.clear();
                          _runSearch('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _results.isEmpty
                    ? const Center(
                        child: Text(
                          'No matching accounts found.',
                          style: TextStyle(color: AppColors.subtleGrey),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _results.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final account = _results[index];
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 6),
                            leading: CircleAvatar(
                              radius: 24,
                              backgroundColor:
                                  AppColors.saffronPrimary.withAlpha(28),
                              backgroundImage: account.avatarUrl != null &&
                                      account.avatarUrl!.isNotEmpty
                                  ? NetworkImage(account.avatarUrl!)
                                  : null,
                              child: account.avatarUrl == null ||
                                      account.avatarUrl!.isEmpty
                                  ? Text(
                                      account.fullName[0].toUpperCase(),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.saffronPrimary,
                                      ),
                                    )
                                  : null,
                            ),
                            title: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    account.handle,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.darkSlate,
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: AppColors.saffronPrimary,
                                ),
                              ],
                            ),
                            subtitle: Text(
                              account.homeCity?.isNotEmpty == true
                                  ? '${account.fullName} • ${account.homeCity}'
                                  : account.fullName,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.subtleGrey,
                              ),
                            ),
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.subtleGrey,
                            ),
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => PublicProfileScreen(
                                    userId: account.id,
                                    fallbackName: account.fullName,
                                    initialProfile: account,
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

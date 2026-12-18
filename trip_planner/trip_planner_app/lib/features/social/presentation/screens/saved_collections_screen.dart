import 'package:flutter/material.dart';

import '../../../../app/theme/app_colors.dart';
import '../../data/services/social_features_service.dart';

/// Bottom sheet to save any Reel, Vlog, or Place to a named Trip Board.
class SaveToBoardSheet extends StatefulWidget {
  final String itemType;
  final String itemRefId;
  final String title;
  final String? subtitle;
  final String? thumbnailUrl;
  final String? mediaUrl;

  const SaveToBoardSheet({
    super.key,
    required this.itemType,
    required this.itemRefId,
    required this.title,
    this.subtitle,
    this.thumbnailUrl,
    this.mediaUrl,
  });

  static Future<void> show(
    BuildContext context, {
    required String itemType,
    required String itemRefId,
    required String title,
    String? subtitle,
    String? thumbnailUrl,
    String? mediaUrl,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.pureWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SaveToBoardSheet(
        itemType: itemType,
        itemRefId: itemRefId,
        title: title,
        subtitle: subtitle,
        thumbnailUrl: thumbnailUrl,
        mediaUrl: mediaUrl,
      ),
    );
  }

  @override
  State<SaveToBoardSheet> createState() => _SaveToBoardSheetState();
}

class _SaveToBoardSheetState extends State<SaveToBoardSheet> {
  final _newBoardCtrl = TextEditingController();
  List<SavedCollection> _collections = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _newBoardCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final cols = await SocialFeaturesService.fetchCollections();
    if (!mounted) return;
    setState(() {
      _collections = cols;
      _loading = false;
    });
  }

  Future<void> _save({String? collectionId, String boardName = 'Saved'}) async {
    final ok = await SocialFeaturesService.saveToCollection(
      collectionId: collectionId,
      itemType: widget.itemType,
      itemRefId: widget.itemRefId,
      title: widget.title,
      subtitle: widget.subtitle,
      thumbnailUrl: widget.thumbnailUrl,
      mediaUrl: widget.mediaUrl,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'Saved to "$boardName"!'
            : 'Sign in to save items to Trip Boards.'),
        backgroundColor: ok ? AppColors.satvikGreen : AppColors.errorRed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Save to Trip Board',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppColors.darkSlate,
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.bookmark_rounded,
                  color: AppColors.saffronPrimary),
              title: const Text('Quick Save (All Saved)'),
              onTap: () => _save(boardName: 'All Saved'),
            ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ..._collections.map(
                (col) => ListTile(
                  leading: const Icon(Icons.folder_special_outlined,
                      color: AppColors.peacockTeal),
                  title: Text(col.name),
                  onTap: () =>
                      _save(collectionId: col.id, boardName: col.name),
                ),
              ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _newBoardCtrl,
                    decoration: const InputDecoration(
                      hintText: 'New board (e.g. Ambaji Trip)...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: () async {
                    final created = await SocialFeaturesService.createCollection(
                      _newBoardCtrl.text,
                    );
                    if (created != null) {
                      await _save(
                        collectionId: created.id,
                        boardName: created.name,
                      );
                    }
                  },
                  child: const Text('Create'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Screen displaying user's Trip Boards and saved Reels/Vlogs/Places.
class SavedCollectionsScreen extends StatefulWidget {
  const SavedCollectionsScreen({super.key});

  @override
  State<SavedCollectionsScreen> createState() => _SavedCollectionsScreenState();
}

class _SavedCollectionsScreenState extends State<SavedCollectionsScreen> {
  List<SavedCollection> _collections = [];
  List<SavedItem> _items = [];
  String? _selectedCollectionId;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final cols = await SocialFeaturesService.fetchCollections();
    final items = await SocialFeaturesService.fetchSavedItems(
      collectionId: _selectedCollectionId,
    );
    if (!mounted) return;
    setState(() {
      _collections = cols;
      _items = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.templeStoneSurface,
      appBar: AppBar(
        title: const Text(
          'Saved Trip Boards',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              children: [
                ChoiceChip(
                  label: const Text('All Saved'),
                  selected: _selectedCollectionId == null,
                  onSelected: (_) {
                    _selectedCollectionId = null;
                    _load();
                  },
                ),
                const SizedBox(width: 8),
                ..._collections.map((c) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(c.name),
                        selected: _selectedCollectionId == c.id,
                        onSelected: (_) {
                          _selectedCollectionId = c.id;
                          _load();
                        },
                      ),
                    )),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                    ? const Center(
                        child: Text(
                          'No saved items yet. Tap Bookmark on any Reel or Vlog!',
                          style: TextStyle(color: AppColors.subtleGrey),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: _items.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, i) {
                          final item = _items[i];
                          return Container(
                            decoration: BoxDecoration(
                              color: AppColors.pureWhite,
                              borderRadius: BorderRadius.circular(14),
                              border:
                                  Border.all(color: AppColors.stoneBorder),
                            ),
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: item.thumbnailUrl?.isNotEmpty == true
                                    ? Image.network(
                                        item.thumbnailUrl!,
                                        width: 56,
                                        height: 56,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, _, _) => const Icon(
                                            Icons.bookmark_rounded),
                                      )
                                    : const Icon(Icons.bookmark_rounded,
                                        color: AppColors.saffronPrimary),
                              ),
                              title: Text(
                                item.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              subtitle: Text(
                                '${item.itemType.toUpperCase()}${item.subtitle != null ? " • ${item.subtitle}" : ""}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontSize: 12, color: AppColors.subtleGrey),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}

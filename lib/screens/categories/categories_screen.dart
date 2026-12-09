import 'package:flutter/material.dart';

import '../../api/api_client.dart';
import '../../api/api_exception.dart';
import '../../models/category_list_item.dart';
import '../../session.dart';
import '../../theme.dart';
import '../../widgets/app_shell.dart';
import '../../widgets/pull_to_refresh.dart';
import '../../widgets/boxes_in_the_way.dart';
import '../../widgets/common.dart';
import 'categories_page.dart';
import 'category_actions.dart';

/// The Categories page connected to the server (IMP-Back docs/api/categories.md).
///
/// - On start it loads `GET /api/categories`. A slow answer to an older request is thrown away.
/// - The + button opens the New category popup (`POST /api/categories`), and Edit opens the same popup filled in
///   (`PUT /api/categories/{id}`). Any employee can use both. The list reloads after each, so the counts are fresh.
/// - Delete works like Remove on Buildings. With Master mode off it first asks to turn Master mode on. Then it loads
///   the list again, asks first for a category no box uses, and sends `DELETE /api/categories/{id}`. For one that
///   boxes still use it goes straight to the server, whose 409 opens the Cannot delete category popup listing them
///   (wireframe 11a, shared with Buildings). Any other refusal shows the server's sentence above the list.
///
/// A loading wheel covers the page while a delete is waiting for the server.
class CategoriesScreen extends StatefulWidget {
  final ApiClient api;

  /// The current sign-in, passed on to the AppShell. With its Master mode off, Delete asks to turn it on first.
  final Session session;

  const CategoriesScreen({super.key, required this.api, required this.session});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> with PullToRefreshState {
  static const _screen = 'Categories';

  List<CategoryListItem>? _categories;
  bool _loading = true;
  String? _error;
  String? _actionError;

  // True while a delete is waiting for the server, which shows the loading wheel
  bool _waiting = false;

  // Counts requests, so only the newest answer is used
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final json = await widget.api.get('/api/categories', screen: _screen) as Map<String, dynamic>;
      final categories = [
        for (final c in json['categories'] as List) CategoryListItem.fromJson(c as Map<String, dynamic>),
      ];
      if (!mounted || id != _requestId) return;
      setState(() {
        _categories = categories;
        _loading = false;
      });
    } on ApiException catch (e) {
      // A set code means ApiClient already opened another screen (D-168), so there is no sentence to show
      _failed(id, e.code == null ? e.message : null);
    } catch (e) {
      // A reply in a shape the model can't read. Without this the loading bar would never stop.
      debugPrint('Categories load failed: $e');
      _failed(id, 'The categories could not be read.');
    }
  }

  void _failed(int id, String? message) {
    if (!mounted || id != _requestId) return;
    setState(() {
      _loading = false;
      _error = message;
    });
  }

  Future<void> _add() async {
    setState(() => _actionError = null);
    final added = await showAddCategory(context, widget.api, screen: _screen);
    if (added != null && mounted) _load();
  }

  Future<void> _edit(CategoryListItem category) async {
    setState(() => _actionError = null);
    final saved = await showEditCategory(context, widget.api, category, screen: _screen);
    if (saved == true && mounted) _load();
  }

  Future<void> _delete(CategoryListItem category) async {
    setState(() => _actionError = null);
    // Master mode only: the same popup and Master sign-in as the sidebar, then carry on with the delete
    if (!await askToTurnOnMasterMode(context, widget.session) || !mounted) return;

    // The counts on screen may be old (another tablet may have moved boxes), so load the list again first.
    await _load();
    if (!mounted || _error != null) return; // The load failed, and the page already shows why
    final current = _categories?.where((c) => c.id == category.id).firstOrNull;
    if (current == null) {
      setState(() => _actionError = "This category doesn't exist.");
      return;
    }

    // Boxes still use it, so the server will refuse, and its 409 lists them. Only an unused category gets the
    // question first, as on Buildings.
    if (!current.inUse) {
      final confirmed = await showConfirmPopup(
        context,
        title: 'Delete ${current.name} permanently?',
        message: 'No boxes use this category. Deleting it is permanent and cannot be undone. '
            'The delete is recorded in the audit log.',
        confirmLabel: 'Delete category',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() => _waiting = true);
    bool reload = true;
    try {
      await widget.api.delete('/api/categories/${category.id}', screen: _screen);
    } on ApiException catch (e) {
      // 403 means Master mode ran out, which a reload can't fix. 404 and 409 mean the list was out of date.
      reload = e.statusCode != 403;
      if (!mounted || e.code != null) {
        // ApiClient already opened another screen, so there is nothing to show here
      } else if (e.statusCode == 409) {
        // Boxes still use it. The popup lists the boxes in the way, like Buildings (wireframe 11a).
        setState(() => _waiting = false);
        await showBoxesInTheWayPopup(
          context,
          title: 'Cannot delete category',
          message: e.message,
          boxes: boxesInTheWay(e.details),
        );
      } else {
        setState(() => _actionError = e.message);
      }
    } catch (e) {
      debugPrint('Category delete failed: $e');
      if (mounted) setState(() => _actionError = 'The category could not be deleted.');
    } finally {
      if (mounted) setState(() => _waiting = false);
    }
    if (mounted && reload) _load();
  }

  @override
  Widget build(BuildContext context) {
    return AppShell(
      session: widget.session,
      active: Section.categories,
      // Listening to the session keeps Delete in step when Master mode is turned on or off from the sidebar
      child: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) => Stack(
          children: [
            CategoriesPage(
              categories: _categories,
              loading: _loading && !pulling,
              error: _error,
              actionError: _actionError,
              masterMode: widget.session.masterMode,
              onAdd: _add,
              onEdit: _edit,
              onDelete: _delete,
              onRetry: _load,
              onRefresh: () => pull(_load),
            ),
            // The loading wheel, which also stops taps until the server answers
            if (_waiting) ...[
              Positioned.fill(child: ModalBarrier(dismissible: false, color: AppColors.overlay)),
              const Center(child: CircularProgressIndicator()),
            ],
          ],
        ),
      ),
    );
  }
}

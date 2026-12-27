import 'dart:async';

import 'package:flutter/foundation.dart';

/// Shared behaviour: listen to a list from a repository and run writes.
abstract class ListViewModel<T> extends ChangeNotifier {
  ListViewModel(Stream<List<T>> source) {
    _subscription = source.listen(
      (items) {
        _items = items;
        _isLoading = false;
        _hasError = false;
        notifyListeners();
      },
      onError: (Object error) {
        debugPrint('Loading failed: $error');
        _isLoading = false;
        _hasError = true;
        notifyListeners();
      },
    );
  }

  late final StreamSubscription<List<T>> _subscription;
  List<T> _items = [];
  bool _isLoading = true;
  bool _hasError = false;
  bool _isSaving = false;
  bool _disposed = false;
  Object? _lastWriteError;

  List<T> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasError => _hasError;
  bool get isSaving => _isSaving;
  Object? get lastWriteError => _lastWriteError;

  @protected
  Future<bool> write(Future<void> Function() action) async {
    if (_isSaving) return false;
    _isSaving = true;
    _lastWriteError = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (error) {
      _lastWriteError = error;
      debugPrint('Saving failed: $error');
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  @override
  void notifyListeners() {
    // A write may finish after the screen has been closed.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _subscription.cancel();
    super.dispose();
  }
}

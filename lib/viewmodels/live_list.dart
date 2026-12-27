import 'list_viewmodel.dart';

/// A live list whose changes are made through [run].
class LiveList<T> extends ListViewModel<T> {
  LiveList(super.source);

  Future<bool> run(Future<void> Function() action) => write(action);
}

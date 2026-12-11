import 'package:flutter/foundation.dart';

import 'result.dart';

/// Fungsi aksi asinkron tanpa argumen.
typedef CommandAction0<T> = Future<Result<T>> Function();

/// Fungsi aksi asinkron dengan satu argumen bertipe [A].
typedef CommandAction1<T, A> = Future<Result<T>> Function(A);

/// Pola Command (sesuai panduan arsitektur resmi Flutter) untuk membungkus aksi
/// asinkron di ViewModel sehingga status `running`, `completed`, `error`, dan
/// `result` terkelola seragam serta mencegah eksekusi ganda (double submit).
abstract class Command<T> extends ChangeNotifier {
  Command();

  bool _running = false;
  Result<T>? _result;

  /// Bernilai `true` saat aksi sedang berjalan.
  bool get running => _running;

  /// Bernilai `true` jika eksekusi terakhir gagal.
  bool get error => _result is Error<T>;

  /// Bernilai `true` jika eksekusi terakhir sukses.
  bool get completed => _result is Ok<T>;

  /// Hasil eksekusi terakhir, atau `null` jika belum/sedang berjalan.
  Result<T>? get result => _result;

  /// Pesan kesalahan terakhir jika gagal, atau `null`.
  String? get errorMessage {
    final current = _result;
    if (current is Error<T>) {
      return current.error.toString().replaceFirst('Exception: ', '');
    }
    return null;
  }

  /// Menghapus hasil/error terakhir.
  void clearResult() {
    if (_result == null) return;
    _result = null;
    notifyListeners();
  }

  /// Menjalankan [action] secara aman tanpa tumpang tindih.
  Future<void> _execute(CommandAction0<T> action) async {
    if (_running) return;

    _running = true;
    _result = null;
    notifyListeners();

    try {
      _result = await action();
    } on Exception catch (e) {
      _result = Result.error(e);
    } catch (e) {
      _result = Result.error(Exception(e.toString()));
    } finally {
      _running = false;
      notifyListeners();
    }
  }
}

/// Command tanpa argumen.
class Command0<T> extends Command<T> {
  Command0(this._action);

  final CommandAction0<T> _action;

  /// Menjalankan aksi command.
  Future<void> execute() async {
    await _execute(_action);
  }
}

/// Command dengan satu argumen bertipe [A].
class Command1<T, A> extends Command<T> {
  Command1(this._action);

  final CommandAction1<T, A> _action;

  /// Menjalankan aksi command dengan [argument].
  Future<void> execute(A argument) async {
    await _execute(() => _action(argument));
  }
}

import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Puts files on the Windows clipboard (CF_HDROP), the same as "Copy" in
/// File Explorer. Pasting with Ctrl+V in Explorer, or in an AnyDesk window,
/// then copies the file.
class WindowsClipboard {
  WindowsClipboard._();

  static final _user32 = DynamicLibrary.open('user32.dll');
  static final _kernel32 = DynamicLibrary.open('kernel32.dll');

  static final _openClipboard =
      _user32.lookupFunction<Int32 Function(IntPtr), int Function(int)>('OpenClipboard');
  static final _emptyClipboard = _user32.lookupFunction<Int32 Function(), int Function()>('EmptyClipboard');
  static final _closeClipboard = _user32.lookupFunction<Int32 Function(), int Function()>('CloseClipboard');
  static final _setClipboardData =
      _user32.lookupFunction<IntPtr Function(Uint32, IntPtr), int Function(int, int)>('SetClipboardData');
  static final _registerFormat = _user32
      .lookupFunction<Uint32 Function(Pointer<Utf16>), int Function(Pointer<Utf16>)>('RegisterClipboardFormatW');
  static final _findWindow = _user32.lookupFunction<IntPtr Function(Pointer<Utf16>, Pointer<Utf16>),
      int Function(Pointer<Utf16>, Pointer<Utf16>)>('FindWindowW');
  static final _getWindowThreadProcessId = _user32.lookupFunction<Uint32 Function(IntPtr, Pointer<Uint32>),
      int Function(int, Pointer<Uint32>)>('GetWindowThreadProcessId');

  static final _globalAlloc =
      _kernel32.lookupFunction<IntPtr Function(Uint32, IntPtr), int Function(int, int)>('GlobalAlloc');
  static final _globalLock =
      _kernel32.lookupFunction<Pointer<Uint8> Function(IntPtr), Pointer<Uint8> Function(int)>('GlobalLock');
  static final _globalUnlock = _kernel32.lookupFunction<Int32 Function(IntPtr), int Function(int)>('GlobalUnlock');
  static final _globalFree = _kernel32.lookupFunction<IntPtr Function(IntPtr), int Function(int)>('GlobalFree');

  static const _cfHdrop = 15;
  static const _gmemMoveableZeroInit = 0x0002 | 0x0040;
  static const _dropFilesSize = 20; // DROPFILES: pFiles, pt.x, pt.y, fNC, fWide
  static const _dropEffectCopy = 1;

  /// The app's own window, so it owns the clipboard data (null when none,
  /// e.g. in tests).
  static int _ownWindow() {
    return using((arena) {
      final hwnd = _findWindow('FLUTTER_RUNNER_WIN32_WINDOW'.toNativeUtf16(allocator: arena), nullptr);
      if (hwnd == 0) return 0;
      final pidOut = arena<Uint32>();
      _getWindowThreadProcessId(hwnd, pidOut);
      return pidOut.value == pid ? hwnd : 0;
    });
  }

  /// Copies [paths] (existing files, absolute) to the clipboard.
  /// Throws a [FileSystemException] or [StateError] when it cannot.
  static void copyFiles(List<String> paths) {
    if (!Platform.isWindows) throw UnsupportedError('Only on Windows');
    if (paths.isEmpty) throw ArgumentError('No files');
    for (final p in paths) {
      if (!File(p).existsSync()) throw FileSystemException('File not found', p);
    }

    // DROPFILES header, then each path as UTF-16 with a null, then a final null.
    final units = <int>[];
    for (final p in paths) {
      units
        ..addAll(p.codeUnits)
        ..add(0);
    }
    units.add(0);
    final size = _dropFilesSize + units.length * 2;

    final hDrop = _globalAlloc(_gmemMoveableZeroInit, size);
    if (hDrop == 0) throw StateError('Out of memory');
    final mem = _globalLock(hDrop);
    final header = mem.cast<Uint32>();
    header[0] = _dropFilesSize; // pFiles: offset of the file list
    header[4] = 1; // fWide: paths are UTF-16
    final list = (mem + _dropFilesSize).cast<Uint16>();
    for (var i = 0; i < units.length; i++) {
      list[i] = units[i];
    }
    _globalUnlock(hDrop);

    // "Preferred DropEffect" = copy, so Explorer copies instead of moving.
    final hEffect = _globalAlloc(_gmemMoveableZeroInit, 4);
    if (hEffect != 0) {
      _globalLock(hEffect).cast<Uint32>().value = _dropEffectCopy;
      _globalUnlock(hEffect);
    }

    var opened = false;
    for (var attempt = 0; attempt < 10 && !opened; attempt++) {
      opened = _openClipboard(_ownWindow()) != 0;
      if (!opened) sleep(const Duration(milliseconds: 30)); // another app holds it
    }
    if (!opened) {
      _globalFree(hDrop);
      if (hEffect != 0) _globalFree(hEffect);
      throw StateError('The clipboard is busy. Try again.');
    }
    try {
      _emptyClipboard();
      if (_setClipboardData(_cfHdrop, hDrop) == 0) {
        _globalFree(hDrop);
        if (hEffect != 0) _globalFree(hEffect);
        throw StateError('Windows refused the clipboard data.');
      }
      // After a successful SetClipboardData the system owns the memory.
      if (hEffect != 0) {
        final format = using((arena) => _registerFormat('Preferred DropEffect'.toNativeUtf16(allocator: arena)));
        if (format == 0 || _setClipboardData(format, hEffect) == 0) _globalFree(hEffect);
      }
    } finally {
      _closeClipboard();
    }
  }
}

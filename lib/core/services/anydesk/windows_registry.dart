import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';

/// Root keys this app reads or writes.
enum RegistryRoot {
  /// HKEY_CURRENT_USER: the only root the app writes to.
  currentUser,

  /// HKEY_CLASSES_ROOT: the merged per-user and machine-wide view (read only).
  classesRoot,
}

/// Thrown when a registry call fails for a reason other than a missing key.
class RegistryException implements Exception {
  RegistryException(this.operation, this.code);
  final String operation;
  final int code;

  @override
  String toString() => 'Registry $operation failed (Windows error $code)';
}

/// Minimal registry access, so the AnyDesk service can be tested without
/// touching the real registry.
abstract class RegistryAccess {
  /// The string value [name] of [path] (null name = the key's default value),
  /// or null when the key or value does not exist.
  String? readString(RegistryRoot root, String path, {String? name});

  /// Writes a REG_SZ value, creating [path] when needed.
  void writeString(RegistryRoot root, String path, String value, {String? name});

  /// Deletes [path] and everything under it. Missing keys are ignored.
  void deleteTree(RegistryRoot root, String path);
}

// ---------------------------------------------------------------------------
// advapi32 bindings (Unicode). Values are passed as arguments, never through
// a shell or a command line.
// ---------------------------------------------------------------------------

typedef _RegGetValueNative = Int32 Function(
    IntPtr hkey, Pointer<Utf16> subKey, Pointer<Utf16> value, Uint32 flags, Pointer<Uint32> type, Pointer<Void> data,
    Pointer<Uint32> size);
typedef _RegGetValueDart = int Function(
    int hkey, Pointer<Utf16> subKey, Pointer<Utf16> value, int flags, Pointer<Uint32> type, Pointer<Void> data,
    Pointer<Uint32> size);

typedef _RegSetKeyValueNative = Int32 Function(
    IntPtr hkey, Pointer<Utf16> subKey, Pointer<Utf16> valueName, Uint32 type, Pointer<Void> data, Uint32 size);
typedef _RegSetKeyValueDart = int Function(
    int hkey, Pointer<Utf16> subKey, Pointer<Utf16> valueName, int type, Pointer<Void> data, int size);

typedef _RegDeleteTreeNative = Int32 Function(IntPtr hkey, Pointer<Utf16> subKey);
typedef _RegDeleteTreeDart = int Function(int hkey, Pointer<Utf16> subKey);

const _errorSuccess = 0;
const _errorFileNotFound = 2;
const _errorMoreData = 234;
const _rrfRtRegSz = 0x00000002; // REG_EXPAND_SZ values are expanded and returned too
const _regSz = 1;

/// The real Windows registry, through advapi32.
class Win32Registry implements RegistryAccess {
  Win32Registry() {
    if (!Platform.isWindows) throw UnsupportedError('The Windows registry is only available on Windows');
  }

  static final _advapi = DynamicLibrary.open('advapi32.dll');
  static final _regGetValue = _advapi.lookupFunction<_RegGetValueNative, _RegGetValueDart>('RegGetValueW');
  static final _regSetKeyValue = _advapi.lookupFunction<_RegSetKeyValueNative, _RegSetKeyValueDart>('RegSetKeyValueW');
  static final _regDeleteTree = _advapi.lookupFunction<_RegDeleteTreeNative, _RegDeleteTreeDart>('RegDeleteTreeW');

  // Predefined handles, sign-extended like the Windows headers define them.
  static int _hkey(RegistryRoot root) => switch (root) {
        RegistryRoot.currentUser => -2147483647, // 0x80000001
        RegistryRoot.classesRoot => -2147483648, // 0x80000000
      };

  @override
  String? readString(RegistryRoot root, String path, {String? name}) {
    return using((arena) {
      final subKey = path.toNativeUtf16(allocator: arena);
      final valueName = name == null ? nullptr : name.toNativeUtf16(allocator: arena);
      final size = arena<Uint32>();

      var status = _regGetValue(_hkey(root), subKey, valueName, _rrfRtRegSz, nullptr, nullptr, size);
      for (var attempt = 0; attempt < 3; attempt++) {
        if (status == _errorFileNotFound) return null;
        if (status != _errorSuccess && status != _errorMoreData) throw RegistryException('read', status);
        final bytes = size.value;
        if (bytes == 0) return '';
        final buffer = arena<Uint8>(bytes + 2);
        status = _regGetValue(_hkey(root), subKey, valueName, _rrfRtRegSz, nullptr, buffer.cast(), size);
        if (status == _errorSuccess) return buffer.cast<Utf16>().toDartString();
        // The value grew between the two calls: ask again.
      }
      throw RegistryException('read', status);
    });
  }

  @override
  void writeString(RegistryRoot root, String path, String value, {String? name}) {
    if (root != RegistryRoot.currentUser) throw ArgumentError('Only HKEY_CURRENT_USER is written');
    using((arena) {
      final subKey = path.toNativeUtf16(allocator: arena);
      final valueName = name == null ? nullptr : name.toNativeUtf16(allocator: arena);
      final data = value.toNativeUtf16(allocator: arena);
      final bytes = (value.length + 1) * 2; // UTF-16 code units plus the terminating null
      final status = _regSetKeyValue(_hkey(root), subKey, valueName, _regSz, data.cast(), bytes);
      if (status != _errorSuccess) throw RegistryException('write', status);
    });
  }

  @override
  void deleteTree(RegistryRoot root, String path) {
    if (root != RegistryRoot.currentUser) throw ArgumentError('Only HKEY_CURRENT_USER is written');
    if (path.trim().isEmpty) throw ArgumentError('Refusing to delete a root key');
    using((arena) {
      final status = _regDeleteTree(_hkey(root), path.toNativeUtf16(allocator: arena));
      if (status != _errorSuccess && status != _errorFileNotFound) throw RegistryException('delete', status);
    });
  }
}

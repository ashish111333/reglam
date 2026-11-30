import 'dart:js_interop';

@JS('localStorage.getItem')
external JSString? _getItem(JSString key);

@JS('localStorage.setItem')
external void _setItem(JSString key, JSString value);

String? readWebLocalStorage(String key) {
  try {
    return _getItem(key.toJS)?.toDart;
  } catch (_) {
    return null;
  }
}

bool writeWebLocalStorage(String key, String value) {
  try {
    _setItem(key.toJS, value.toJS);
    return true;
  } catch (_) {
    return false;
  }
}

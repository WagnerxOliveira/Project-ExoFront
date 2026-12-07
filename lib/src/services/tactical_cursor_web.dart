import 'dart:js_interop';

@JS()
extension type _JsStyle._(JSObject _) implements JSObject {
  external set cursor(JSString value);
  external void setProperty(JSString property, JSString value);
}

@JS()
extension type _JsStyledElement._(JSObject _) implements JSObject {
  external _JsStyle get style;
}

@JS()
extension type _JsCursorDocument._(JSObject _) implements JSObject {
  external _JsStyledElement? get documentElement;
  external _JsStyledElement? get body;
}

@JS('document')
external _JsCursorDocument get _document;

void platformApplyTacticalCursor(String cssValue) {
  try {
    final jsVal = cssValue.toJS;
    final rootStyle = _document.documentElement?.style;
    rootStyle?.setProperty('--terravein-cursor'.toJS, jsVal);
    rootStyle?.cursor = jsVal;
    _document.body?.style.cursor = jsVal;
  } on Object {
    // Ignore in restricted headless contexts
  }
}

import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

@JS('Blob')
extension type _JsBlob._(JSObject _) implements JSObject {
  external factory _JsBlob(JSArray<JSAny> parts, _JsBlobOptions options);
}

extension type _JsBlobOptions._(JSObject _) implements JSObject {
  external factory _JsBlobOptions({JSString type});
}

@JS('URL')
extension type _JsUrl._(JSObject _) implements JSObject {
  external static JSString createObjectURL(_JsBlob blob);
  external static void revokeObjectURL(JSString url);
}

@JS('document')
external _JsDocument get _document;

extension type _JsDocument._(JSObject _) implements JSObject {
  external _JsAnchorElement createElement(JSString tag);
  external _JsElement? get body;
}

extension type _JsElement._(JSObject _) implements JSObject {
  external void appendChild(_JsElement child);
  external void remove();
}

extension type _JsAnchorElement._(JSObject _) implements _JsElement {
  external set href(JSString value);
  external set download(JSString value);
  external void click();
}

Future<String?> saveMatchExportFile({
  required String filename,
  required String jsonContent,
}) async {
  final bytes = Uint8List.fromList(utf8.encode(jsonContent));
  final parts = <JSAny>[bytes.toJS].toJS;
  final blob = _JsBlob(
    parts,
    _JsBlobOptions(type: 'application/json;charset=utf-8'.toJS),
  );
  final url = _JsUrl.createObjectURL(blob);
  final anchor = _document.createElement('a'.toJS);
  anchor.href = url;
  anchor.download = filename.toJS;
  _document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  _JsUrl.revokeObjectURL(url);
  return filename;
}

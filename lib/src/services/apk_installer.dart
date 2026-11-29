export 'apk_installer_stub.dart'
    if (dart.library.io) 'apk_installer_io.dart'
    if (dart.library.js_interop) 'apk_installer_web.dart';

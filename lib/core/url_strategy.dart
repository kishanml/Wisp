/// Clean paths on the web (`/view/abc`), nothing at all anywhere else.
///
/// Without this Flutter web keeps the route in the URL fragment, and a
/// link like `wisp.web.app/view/abc` never reaches the router.
library;

export 'url_strategy_stub.dart'
    if (dart.library.js_interop) 'url_strategy_web.dart';

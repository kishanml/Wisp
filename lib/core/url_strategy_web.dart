import 'package:flutter_web_plugins/url_strategy.dart';

/// Drops the `#` so view and join links are ordinary paths.
void configureUrlStrategy() => usePathUrlStrategy();

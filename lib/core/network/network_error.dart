import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// নেট নেই, ধীর বা আটকে গেছে বোঝায় এমন ত্রুটি কি না।
bool isNetworkError(Object e) =>
    e is SocketException ||
    e is HandshakeException ||
    e is TimeoutException ||
    e is http.ClientException ||
    e is AuthRetryableFetchException;

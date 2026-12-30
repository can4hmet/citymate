import 'dart:convert';
import 'dart:io';

/// Supabase reports provider availability separately from a user's identities.
/// A linked identity is not a fallback when its provider has been disabled.
Future<Set<String>> enabledProviders(String url, String apiKey) async {
  final http = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    final request = await http.getUrl(Uri.parse('$url/auth/v1/settings'));
    request.followRedirects = false;
    request.headers.set('apikey', apiKey);
    final response = await request.close().timeout(const Duration(seconds: 5));
    if (response.statusCode != 200) throw const HttpException('Auth settings');
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 5));
    final settings = jsonDecode(body);
    if (settings case {'external': final Map<String, dynamic> flags}) {
      return {
        for (final item in flags.entries)
          if (item.value == true) item.key,
      };
    }
    throw const FormatException('Auth settings');
  } finally {
    http.close(force: true);
  }
}

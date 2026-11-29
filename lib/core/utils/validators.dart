String? validateApiKey(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return 'Paste your API key';
  if (v.contains(RegExp(r'\s'))) return 'A key cannot contain spaces';
  if (v.length < 8) return 'That key looks too short';
  return null;
}

/// Empty is allowed (falls back to the default endpoint). HTTPS only.
String? validateBaseUrl(String? value) {
  final v = (value ?? '').trim();
  if (v.isEmpty) return null;
  final uri = Uri.tryParse(v);
  if (uri == null || uri.host.isEmpty) return 'Enter a valid URL';
  if (uri.scheme != 'https') return 'The URL must start with https://';
  return null;
}

String? validatePersonaName(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 2) return 'Give your mode a name (2+ characters)';
  if (v.length > 30) return 'Keep the name under 30 characters';
  return null;
}

String? validatePersonaPrompt(String? value) {
  final v = (value ?? '').trim();
  if (v.length < 20) {
    return 'Describe how this mode should behave (at least 20 characters)';
  }
  if (v.length > 2000) return 'Keep the instructions under 2000 characters';
  return null;
}

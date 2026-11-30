import 'dart:convert';

/// Minimal RFC 4180 CSV parser (quoted fields, escaped quotes, CRLF/LF).
List<List<String>> parseCsv(String input) {
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;
  var i = 0;
  final n = input.length;
  // Strip a UTF-8 BOM if present.
  if (n > 0 && input.codeUnitAt(0) == 0xFEFF) i = 1;
  while (i < n) {
    final c = input[i];
    if (inQuotes) {
      if (c == '"') {
        if (i + 1 < n && input[i + 1] == '"') {
          field.write('"');
          i += 2;
          continue;
        }
        inQuotes = false;
        i++;
        continue;
      }
      field.write(c);
      i++;
      continue;
    }
    if (c == '"') {
      inQuotes = true;
    } else if (c == ',') {
      row.add(field.toString());
      field.clear();
    } else if (c == '\r') {
      // handled with \n
    } else if (c == '\n') {
      row.add(field.toString());
      field.clear();
      rows.add(row);
      row = <String>[];
    } else {
      field.write(c);
    }
    i++;
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

/// Parses CSV text into maps keyed by the (trimmed) header names.
List<Map<String, String>> parseCsvMaps(String input) {
  final rows = parseCsv(input);
  if (rows.isEmpty) return const [];
  final header = rows.first.map((h) => h.trim()).toList();
  final out = <Map<String, String>>[];
  for (final r in rows.skip(1)) {
    if (r.every((c) => c.trim().isEmpty)) continue;
    final m = <String, String>{};
    for (var j = 0; j < header.length; j++) {
      m[header[j]] = j < r.length ? r[j].trim() : '';
    }
    out.add(m);
  }
  return out;
}

/// The website serves data.csv base64-encoded. Mirrors the site's
/// decodeCsvPayload(): decode if the result looks like the CSV, otherwise
/// return the text unchanged.
String decodeCsvPayload(String raw) {
  final t = raw.trim();
  if (t.contains('kavu_name')) return raw;
  try {
    final decoded = utf8.decode(base64.decode(t.replaceAll(RegExp(r'\s'), '')));
    if (decoded.contains('kavu_name')) return decoded;
  } catch (_) {}
  return raw;
}

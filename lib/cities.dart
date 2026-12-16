import 'dart:math';

/// A place for the prayer times, from GeoNames (tool/build_cities.py).
class City {
  const City(this.name, this.country, this.lat, this.lng, [this.other = '']);
  final String name, country;
  final double lat, lng;
  final String other; // other names, for the search
}

List<City> parseCities(String file) {
  final out = <City>[];
  var country = '';
  for (final line in file.split('\n')) {
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      country = line.substring(1).trim();
      continue;
    }
    final f = line.trim().split('\t');
    out.add(City(f[0], country, double.parse(f[1]), double.parse(f[2]),
        f.length > 3 ? f[3] : ''));
  }
  return out;
}

/// Names beginning with [query] first; Somalia first among equals.
List<City> findCities(List<City> all, String query) {
  final q = query.trim().toLowerCase();
  if (q.length < 2) return const [];
  int rank(City c) {
    final name = c.name.toLowerCase(), other = c.other.toLowerCase();
    if (name == q) return 0;
    if (', $other,'.contains(', $q,')) return 1;
    if (name.startsWith(q)) return 2;
    if (', $other'.contains(', $q')) return 3;
    if (name.contains(q)) return 4;
    return c.country.toLowerCase().startsWith(q) ? 5 : 9;
  }

  final found = [
    for (final c in all)
      if (rank(c) case final r when r < 9) (r, c),
  ];
  int home(City c) => c.country == 'Somalia' ? 0 : 1;
  found.sort((a, b) {
    if (a.$1 != b.$1) return a.$1 - b.$1;
    final h = home(a.$2) - home(b.$2);
    return h != 0 ? h : a.$2.name.compareTo(b.$2.name);
  });
  return [for (final (_, c) in found.take(60)) c];
}

City nearestCity(List<City> all, double lat, double lng) {
  double far(City c) {
    final y = c.lat - lat;
    final x = ((c.lng - lng + 540) % 360 - 180) * cos(lat * pi / 180);
    return x * x + y * y;
  }

  return all.reduce((a, b) => far(a) <= far(b) ? a : b);
}

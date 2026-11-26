/// A crew member, built from a user record returned by the REST API.
///
/// The API returns a lot of fields; we keep only what the screens need and
/// fall back to safe defaults so one bad record never crashes the list.
class Worker {
  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String imageUrl;
  final int age;
  final String role;
  final String department;
  final String company;
  final String siteAddress;

  const Worker({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.imageUrl,
    required this.age,
    required this.role,
    required this.department,
    required this.company,
    required this.siteAddress,
  });

  String get fullName => '$firstName $lastName'.trim();

  /// Two-letter initials, used when the profile photo can't load.
  String get initials {
    final f = firstName.isNotEmpty ? firstName[0] : '';
    final l = lastName.isNotEmpty ? lastName[0] : '';
    final both = '$f$l'.toUpperCase();
    return both.isEmpty ? '?' : both;
  }

  factory Worker.fromJson(Map<String, dynamic> json) {
    final company = _map(json['company']);
    final address = _map(company['address']).isNotEmpty
        ? _map(company['address'])
        : _map(json['address']);

    return Worker(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: _str(json['firstName']),
      lastName: _str(json['lastName']),
      email: _str(json['email']),
      phone: _str(json['phone']),
      imageUrl: _str(json['image']),
      age: (json['age'] as num?)?.toInt() ?? 0,
      role: _str(company['title'], fallback: 'Crew member'),
      department: _str(company['department'], fallback: 'General'),
      company: _str(company['name']),
      siteAddress: _formatAddress(address),
    );
  }

  static Map<String, dynamic> _map(Object? value) =>
      value is Map<String, dynamic> ? value : const {};

  static String _str(Object? value, {String fallback = ''}) {
    final s = value?.toString().trim() ?? '';
    return s.isEmpty ? fallback : s;
  }

  /// "123 Main St, Austin, Texas" - skips any missing parts.
  static String _formatAddress(Map<String, dynamic> a) {
    final parts = [a['address'], a['city'], a['state']]
        .map((p) => p?.toString().trim() ?? '')
        .where((p) => p.isNotEmpty);
    return parts.join(', ');
  }
}

/// One page of workers plus the total count, for infinite scrolling.
class WorkerPage {
  final List<Worker> workers;
  final int total;

  const WorkerPage({required this.workers, required this.total});

  factory WorkerPage.fromJson(Map<String, dynamic> json) {
    final raw = json['users'];
    final list = raw is List ? raw : const [];
    return WorkerPage(
      workers: list
          .whereType<Map<String, dynamic>>()
          .map(Worker.fromJson)
          .toList(),
      total: (json['total'] as num?)?.toInt() ?? list.length,
    );
  }
}

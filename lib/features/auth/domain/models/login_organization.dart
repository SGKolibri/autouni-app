import 'package:dio/dio.dart';

/// Organização oferecida pelo backend quando o login é ambíguo.
class LoginOrganization {
  const LoginOrganization({required this.slug, required this.name});

  final String slug;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LoginOrganization && other.slug == slug && other.name == name;

  @override
  int get hashCode => Object.hash(slug, name);
}

/// O e-mail e a senha valem em mais de uma organização: o backend respondeu
/// 400 com `organizations` e o login precisa ser refeito com uma delas.
///
/// Isso também prova que a senha está correta (o backend só lista as
/// organizações em que ela confere).
class OrganizationChoiceRequiredException implements Exception {
  const OrganizationChoiceRequiredException(this.organizations);

  final List<LoginOrganization> organizations;

  /// Lê `{ message, organizations: [{ slug, name }] }` de uma resposta 400.
  /// Devolve `null` para qualquer outro erro.
  static OrganizationChoiceRequiredException? fromError(Object? error) {
    final dio = error is DioException ? error : null;
    if (dio?.response?.statusCode != 400) return null;
    final body = dio!.response!.data;
    if (body is! Map) return null;
    final raw = body['organizations'];
    if (raw is! List) return null;
    final organizations = [
      for (final item in raw)
        if (item is Map && item['slug'] is String && item['name'] is String)
          LoginOrganization(
            slug: item['slug'] as String,
            name: item['name'] as String,
          ),
    ];
    return organizations.length > 1
        ? OrganizationChoiceRequiredException(organizations)
        : null;
  }

  @override
  String toString() =>
      'OrganizationChoiceRequiredException(${organizations.map((o) => o.slug).join(', ')})';
}

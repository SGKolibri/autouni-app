import 'package:autouni_app/core/config/app_config.dart';
import 'package:autouni_app/core/config/flavor.dart';
import 'package:autouni_app/core/network/api_exception.dart';
import 'package:autouni_app/core/network/auth_token_store.dart';
import 'package:autouni_app/core/network/dio_client.dart';
import 'package:autouni_app/core/network/token_refresher.dart';
import 'package:autouni_app/features/auth/data/repositories/http_auth_repository.dart';
import 'package:autouni_app/features/auth/domain/models/login_organization.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../support/fake_http_adapter.dart';

class _MockTokenRefresher extends Mock implements TokenRefresher {}

const _loginBody = <String, dynamic>{
  'user': {
    'id': 'u1',
    'email': 'ana@uni.br',
    'name': 'Ana',
    'role': 'ADMIN',
    'createdAt': '2025-01-01T00:00:00.000Z',
  },
  'accessToken': 'access-1',
  'refreshToken': 'refresh-1',
};

void main() {
  late InMemoryAuthTokenStore tokenStore;

  (HttpAuthRepository, FakeHttpAdapter) build(FakeResponse response) {
    final adapter = FakeHttpAdapter.always(response);
    final dio = buildAppDio(
      config: AppConfig.forFlavor(Flavor.prod, apiBaseUrl: 'https://api.test'),
      tokenStore: tokenStore,
      refresher: _MockTokenRefresher(),
    )..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    return (HttpAuthRepository(dio: dio, tokenStore: tokenStore), adapter);
  }

  setUp(() => tokenStore = InMemoryAuthTokenStore());

  group('HttpAuthRepository.login com organização', () {
    test('envia o slug quando informado', () async {
      final (repository, adapter) = build(FakeResponse(200, body: _loginBody));

      await repository.login(
        email: 'ana@uni.br',
        password: 'secret123',
        organization: 'casa-teste',
      );

      expect(adapter.requests.single.data, {
        'email': 'ana@uni.br',
        'password': 'secret123',
        'organization': 'casa-teste',
      });
    });

    test(
      '400 com organizations vira OrganizationChoiceRequiredException',
      () async {
        final (repository, _) = build(
          FakeResponse(
            400,
            body: {
              'message': 'Informe a organização para entrar',
              'organizations': [
                {'slug': 'default', 'name': 'Organização padrão'},
                {'slug': 'casa-teste', 'name': 'Casa de Teste IR'},
              ],
            },
          ),
        );

        await expectLater(
          repository.login(email: 'ana@uni.br', password: 'secret123'),
          throwsA(
            isA<OrganizationChoiceRequiredException>().having(
              (e) => e.organizations,
              'organizations',
              const [
                LoginOrganization(slug: 'default', name: 'Organização padrão'),
                LoginOrganization(slug: 'casa-teste', name: 'Casa de Teste IR'),
              ],
            ),
          ),
        );
        expect(await tokenStore.readAccessToken(), isNull);
      },
    );

    test('400 comum continua BadRequestException', () async {
      final (repository, _) = build(
        FakeResponse(
          400,
          body: {
            'message': ['email must be an email'],
          },
        ),
      );

      await expectLater(
        repository.login(email: 'ana@uni.br', password: 'secret123'),
        throwsA(isA<BadRequestException>()),
      );
    });
  });
}

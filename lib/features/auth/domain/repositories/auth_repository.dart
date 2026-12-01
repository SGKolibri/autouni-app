import '../models/user.dart';

/// Contrato de autenticação consumido pela camada de apresentação.
///
/// As falhas chegam como `ApiException` (camada core), nunca como erro cru
/// do cliente HTTP.
abstract interface class AuthRepository {
  /// Autentica com e-mail e senha, guarda os tokens da sessão e devolve o
  /// usuário autenticado.
  ///
  /// [organization] é o slug da organização. Só é preciso quando o mesmo
  /// e-mail e senha valem em mais de uma: nesse caso, sem ele, o login falha
  /// com `OrganizationChoiceRequiredException` listando as opções.
  Future<User> login({
    required String email,
    required String password,
    String? organization,
  });

  /// Recupera o usuário da sessão guardada no dispositivo, sem ir à rede.
  /// Devolve `null` (e descarta os tokens) se não houver sessão aproveitável.
  Future<User?> restoreSession();

  /// Encerra a sessão: avisa o backend (melhor esforço — sem rede, o logout
  /// local acontece do mesmo jeito) e apaga os tokens do aparelho.
  Future<void> logout();

  /// Pede o e-mail de recuperação de senha para [email].
  Future<void> requestPasswordReset({required String email});
}

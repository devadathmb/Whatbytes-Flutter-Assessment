import 'auth_repository.dart';

/// Signs in (or creates the account on first use) with Google.
class SignInWithGoogle {
  const SignInWithGoogle(this._repo);
  final AuthRepository _repo;

  Future<void> call() => _repo.signInWithGoogle();
}

import 'app_user.dart';
import 'auth_repository.dart';

class WatchAuthState {
  WatchAuthState(this._repo);
  final AuthRepository _repo;
  Stream<AppUser?> call() => _repo.authStateChanges();
}

class SignIn {
  SignIn(this._repo);
  final AuthRepository _repo;
  Future<void> call(String email, String password) =>
      _repo.signIn(email, password);
}

class RegisterUser {
  RegisterUser(this._repo);
  final AuthRepository _repo;
  Future<void> call(String email, String password) =>
      _repo.register(email, password);
}

class SignOut {
  SignOut(this._repo);
  final AuthRepository _repo;
  Future<void> call() => _repo.signOut();
}

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/auth_repository_impl.dart';
import '../domain/app_user.dart';
import '../domain/auth_google_usecase.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_usecases.dart';

final firebaseAuthProvider =
    Provider<FirebaseAuth>((ref) => FirebaseAuth.instance);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => AuthRepositoryImpl(ref.watch(firebaseAuthProvider)),
);

final watchAuthStateUseCaseProvider =
    Provider((ref) => WatchAuthState(ref.watch(authRepositoryProvider)));
final signInUseCaseProvider =
    Provider((ref) => SignIn(ref.watch(authRepositoryProvider)));
final registerUseCaseProvider =
    Provider((ref) => RegisterUser(ref.watch(authRepositoryProvider)));
final signInWithGoogleUseCaseProvider =
    Provider((ref) => SignInWithGoogle(ref.watch(authRepositoryProvider)));
final signOutUseCaseProvider =
    Provider((ref) => SignOut(ref.watch(authRepositoryProvider)));

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(watchAuthStateUseCaseProvider)(),
);

/// The currently signed-in user (null if signed out / still loading).
final currentUserProvider =
    Provider<AppUser?>((ref) => ref.watch(authStateProvider).value);

class AuthController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(signInUseCaseProvider)(email, password),
    );
  }

  Future<void> register(String email, String password) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(registerUseCaseProvider)(email, password),
    );
  }

  Future<void> signInWithGoogle() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(signInWithGoogleUseCaseProvider)(),
    );
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() => ref.read(signOutUseCaseProvider)());
  }
}

final authControllerProvider =
    AsyncNotifierProvider<AuthController, void>(AuthController.new);
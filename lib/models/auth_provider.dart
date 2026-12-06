import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mail_tracking_service/services/auth_repository.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:mail_tracking_service/services/storage_repository.dart';

class AppAuthProvider extends ChangeNotifier {
  final AuthRepository _authRepository;
  final StorageRepository _storageRepository;

  User? _user;
  bool _isLoading = false;
  late final StreamSubscription<User?> _userSubscription;

  User? get user => _user;
  bool get isAuthenticated => _user != null;
  bool get isLoading => _isLoading;

  AppAuthProvider(
      this._authRepository,
      this._storageRepository,
      ) {
    _user = _authRepository.currentUser;

    _userSubscription = _authRepository.userChanges.listen((user) {
      _user = user;
      notifyListeners();
    });
  }

  @override
  void dispose() {
    _userSubscription.cancel();
    super.dispose();
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String name
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.signUp(email: email, password: password, name: name);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signIn({required String email, required String password}) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.signIn(email: email, password: password);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.changePassword(currentPassword: currentPassword,
          newPassword: newPassword);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _authRepository.signOut();
  }

  Future<void> updatePhoto({String? photoUrl}) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.updatePhoto(photoUrl: photoUrl);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateName({required String name}) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.updateName(name: name);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> sendPasswordReset({required String email}) async {
    try {
      _isLoading = true;
      notifyListeners();
      await _authRepository.sendPasswordReset(email: email);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> uploadAvatar({
    required Uint8List bytes,
    required String extension,
  }) async {
    final user = _user;

    if (user == null) {
      throw Exception('Необхідно увійти в акаунт');
    }

    final ext = extension.toLowerCase().replaceFirst('.', '');

    if (!['jpg', 'jpeg', 'png'].contains(ext)) {
      throw Exception('Дозволені формати: JPG, JPEG, PNG');
    }

    if (bytes.length > 5 * 1024 * 1024) {
      throw Exception('Розмір фото не повинен перевищувати 5 МБ');
    }

    final contentType = ext == 'png' ? 'image/png' : 'image/jpeg';

    final path =
        '${user.uid}/${DateTime.now().millisecondsSinceEpoch}.$ext';

    _isLoading = true;
    notifyListeners();

    try {
      final url = await _storageRepository.uploadImage(
        bucket: 'avatars',
        path: path,
        bytes: bytes,
        contentType: contentType,
      );

      try {
        await _authRepository.updatePhoto(photoUrl: url);
        await _authRepository.currentUser?.reload();
        _user = _authRepository.currentUser;
        notifyListeners();
      } catch (e) {
        try {
          await _storageRepository.delete(
            bucket: 'avatars',
            path: path,
          );
        } catch (_) {}

        rethrow;
      }
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
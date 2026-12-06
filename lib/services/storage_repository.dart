import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class FileUploadException implements Exception {
  final String message;

  const FileUploadException(this.message);

  @override
  String toString() => message;
}

abstract class StorageRepository {
  Future<String> uploadImage({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  });

  Future<void> delete({required String bucket, required String path});
}

class SupabaseStorageRepository implements StorageRepository {
  final SupabaseClient _client;

  SupabaseStorageRepository({SupabaseClient? client})
      : _client = client ?? Supabase.instance.client;

  @override
  Future<String> uploadImage({
    required String bucket,
    required String path,
    required Uint8List bytes,
    required String contentType,
  }) async {
    try {
      await _client.storage.from(bucket).uploadBinary(
        path,
        bytes,
        fileOptions: FileOptions(contentType: contentType),
      );
      return _client.storage.from(bucket).getPublicUrl(path);
    } on StorageException catch (e) {
      debugPrint('Supabase Storage error: $e');
      debugPrint('Message: ${e.message}');
      debugPrint('Status: ${e.statusCode}');
      debugPrint('Error: ${e.error}');

      throw const FileUploadException('Не вдалося завантажити файл');
    } catch (_) {
      throw const FileUploadException('Не вдалося завантажити файл. Перевірте з\'єднання');
    }
  }

  @override
  Future<void> delete({required String bucket, required String path}) async {
    try {
      await _client.storage.from(bucket).remove([path]);
    } catch (_) {
      throw const FileUploadException('Не вдалося видалити файл');
    }
  }
}
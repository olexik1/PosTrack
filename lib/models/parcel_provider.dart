import 'package:flutter/material.dart';
import 'package:mail_tracking_service/models/parcel.dart';
import 'package:mail_tracking_service/models/parcel_carrier.dart';
import 'package:mail_tracking_service/models/parcel_form_values.dart';
import 'package:mail_tracking_service/models/parcel_status.dart';
import 'package:mail_tracking_service/models/parcel_repository.dart';
import 'package:mail_tracking_service/models/status_history.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:mail_tracking_service/services/storage_repository.dart';

enum SortOrder {
  newFirst('Спочатку нові (за датою)'), oldFirst('Спочатку старі (за датою)');
  final String label;
  const SortOrder(this.label);
}

class ParcelProvider extends ChangeNotifier {
  final ParcelRepository _repository;
  final StorageRepository _storageRepository;

  // // --------------- Взаємодія з БД та UI ---------------
  StreamSubscription<List<Parcel>>? _subscription;
  String? _ownerId;
  List<Parcel> _parcels = [];
  bool _isLoading = false;
  bool _isSaving = false;
  String? _error;

  // --------------- Поля для пошуку та фільтрування ---------------
  String searchQuery;
  ParcelStatus? selectedStatus;
  ParcelCarrier? selectedCarrier;
  SortOrder? sortOrder;
  int currentPage;
  int itemsPerPage;

  // --------------- Методи пошуку та фільтрування ---------------
  void setSearchQuery(String query) {
    searchQuery = query;
    currentPage = 1;
    notifyListeners();
  }

  void setStatusFilter(ParcelStatus? status) {
    selectedStatus = status;
    currentPage = 1;
    notifyListeners();
  }

  void setCarrierFilter(ParcelCarrier? carrier) {
    selectedCarrier = carrier;
    currentPage = 1;
    notifyListeners();
  }

  void setSortOrder(SortOrder? order) {
    sortOrder = order;
    currentPage = 1;
    notifyListeners();
  }

  void setCurrentPage(int page) {
    if(page <= totalPages && page >= 1) {
      currentPage = page;
      notifyListeners();
    }
  }

  void setItemsPerPage(int items) {
    if(items >= 1) {
      itemsPerPage = items;
      currentPage = 1;
      notifyListeners();
    }
  }

  void nextPage() {
    if (hasNextPage) {
      currentPage++;
      notifyListeners();
    }
  }

  void previousPage() {
    if (hasPreviousPage) {
      currentPage--;
      notifyListeners();
    }
  }

  void resetFilters() {
    searchQuery = "";
    selectedStatus = null;
    selectedCarrier = null;
    sortOrder = SortOrder.newFirst;
    currentPage = 1;
    notifyListeners();
  }

  // --------------- Конструктор  ---------------
  ParcelProvider(
      this._repository,
      this._storageRepository, {
        this.searchQuery = '',
        this.selectedStatus,
        this.selectedCarrier,
        this.sortOrder = SortOrder.newFirst,
        this.currentPage = 1,
        this.itemsPerPage = 3,
      });

  // --------------- Геттери  ---------------
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get error => _error;

  // Отримання посилок для конкретного користувача
  void setUser(String? uid) {
    if (uid == _ownerId) return;
    _ownerId = uid;
    _subscription?.cancel();
    _parcels = [];
    _error = null;

    if (uid == null) {
      _isLoading = false;
      return;
    }

    _isLoading = true;
    _subscription = _repository.watchParcels(uid).listen(
          (list) {
        _parcels = list;
        _isLoading = false;
        _error = null;
        notifyListeners();
      },
      onError: (_) {
        _isLoading = false;
        _error = 'Не вдалося завантажити посилки';
        notifyListeners();
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  // --------------- Допоміжні методи та CRUD посилок ---------------
  Parcel? byId(String id) => _parcels.where((p) => p.id == id).firstOrNull;

  Stream<List<StatusHistory>> historyOf(String id) =>
      _repository.watchStatusHistory(id);

  bool isTrackingNumberTaken(String number, {String? excludeId}) =>
      _parcels.any((p) => p.trackingNumber == number && p.id != excludeId);

  Future<void> _run(Future<void> Function() action) async {
    _isSaving = true;
    notifyListeners();
    try {
      await action();
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  Future<void> addFromForm(ParcelFormValues v) {
    final uid = _ownerId;

    if (uid == null) {
      throw StateError('Користувач не авторизований');
    }

    final now = DateTime.now();

    final parcel = Parcel(
      '',
      uid,
      v.title,
      v.trackingNumber,
      v.carrier,
      v.status,
      v.date,
      v.sender,
      v.recipient,
      v.note,
      now,
      now,
      null,
    );

    return _run(() async {
      final id = await _repository.addParcel(parcel);

      if (v.photoBytes == null) return;

      final extension = v.photoExtension!;
      final path =
          '$uid/$id/${DateTime.now().millisecondsSinceEpoch}.$extension';

      String? uploadedUrl;

      try {
        uploadedUrl = await _storageRepository.uploadImage(
          bucket: 'parcel-photos',
          path: path,
          bytes: v.photoBytes!,
          contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
        );

        final savedParcel = Parcel(
          id,
          uid,
          v.title,
          v.trackingNumber,
          v.carrier,
          v.status,
          v.date,
          v.sender,
          v.recipient,
          v.note,
          now,
          DateTime.now(),
          uploadedUrl,
        );

        await _repository.updateParcel(savedParcel);
      } catch (_) {
        try {
          await _storageRepository.delete(
            bucket: 'parcel-photos',
            path: path,
          );
        } catch (_) {}

        try {
          await _repository.deleteParcel(id);
        } catch (_) {}

        rethrow;
      }
    });
  }

  Future<void> updateFromForm(String id, ParcelFormValues v) {
    final old = byId(id);

    if (old == null) {
      throw StateError('Посилку не знайдено');
    }

    return _run(() async {
      String? photoUrl = old.photoUrl;
      String? uploadedPath;

      try {
        if (v.removePhoto) {
          photoUrl = null;
        } else if (v.photoBytes != null) {
          final uid = _ownerId;

          if (uid == null) {
            throw StateError('Користувач не авторизований');
          }

          final extension = v.photoExtension!;
          uploadedPath =
          '$uid/$id/${DateTime.now().millisecondsSinceEpoch}.$extension';

          photoUrl = await _storageRepository.uploadImage(
            bucket: 'parcel-photos',
            path: uploadedPath,
            bytes: v.photoBytes!,
            contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
          );
        }

        final updated = Parcel(
          old.id,
          old.ownerId,
          v.title,
          v.trackingNumber,
          v.carrier,
          v.status,
          v.date,
          v.sender,
          v.recipient,
          v.note,
          old.createdAt,
          DateTime.now(),
          photoUrl,
        );

        final entry = v.status != old.status
            ? StatusHistory(v.status, DateTime.now())
            : null;

        await _repository.updateParcel(
          updated,
          historyEntry: entry,
        );
      } catch (_) {
        if (uploadedPath != null) {
          try {
            await _storageRepository.delete(
              bucket: 'parcel-photos',
              path: uploadedPath,
            );
          } catch (_) {}
        }

        rethrow;
      }
    });
  }

  Future<void> changeStatus(String id, ParcelStatus status, String? branch) =>
      _run(() => _repository.changeStatus(
        id,
        StatusHistory(status, DateTime.now(),
            (branch == null || branch.isEmpty) ? null : branch),
      ));

  Future<void> deleteParcel(String id) =>
      _run(() => _repository.deleteParcel(id));

  List<Parcel> get filteredParcels {
    final query = searchQuery.trim().toLowerCase();

    return _parcels.where((p) {
      final matchesSearch = query.isEmpty ||
      p.title.toLowerCase().contains(query) ||
      p.trackingNumber.toLowerCase().contains(query);

      final matchesStatus = selectedStatus == null ||
      p.status == selectedStatus;

      final matchesCarrier = selectedCarrier == null ||
      p.carrier == selectedCarrier;

      return matchesSearch && matchesStatus && matchesCarrier;
    }).toList();
  }

  List<Parcel> get sortedParcels {
    var parcels = [...filteredParcels];

    if(sortOrder == SortOrder.newFirst) {
      parcels.sort((p1, p2) => p2.date.compareTo(p1.date));
    }
    else {
      parcels.sort((p1, p2) => p1.date.compareTo(p2.date));
    }

    return parcels;
  }

  List<Parcel> get visibleParcels =>
      sortedParcels.skip((currentPage - 1) * itemsPerPage).take(itemsPerPage).toList();
  int get totalPages =>
      (itemsPerPage == 0) ? 0 : (sortedParcels.length / itemsPerPage).ceil();
  int get totalFilteredParcels => filteredParcels.length;

  bool get hasNextPage {
    if(currentPage + 1 <= totalPages) {
      return true;
    }
    else {
      return false;
    }
  }

  bool get hasPreviousPage {
    if(currentPage - 1 > 0) {
      return true;
    }
    else {
      return false;
    }
  }

  int countByStatus(ParcelStatus status) {
    return _parcels.where((p) => p.status == status).toList().length;
  }

  List<Parcel> recentParcels(int n) {
    if (n <= 0) return [];

    final parcels = [..._parcels];

    parcels.sort((a, b) => b.date.compareTo(a.date));

    return parcels.take(n).toList();
  }

  void reload() {
    final uid = _ownerId;
    _ownerId = null;
    setUser(uid);
    notifyListeners();
  }
}
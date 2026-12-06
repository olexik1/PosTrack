import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mail_tracking_service/models/parcel.dart';
import 'package:mail_tracking_service/models/parcel_carrier.dart';
import 'package:mail_tracking_service/models/parcel_repository.dart';
import 'package:mail_tracking_service/models/parcel_status.dart';
import 'package:mail_tracking_service/models/status_history.dart';

class FirestoreParcelRepository implements ParcelRepository {
  final FirebaseFirestore _db;

  FirestoreParcelRepository({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  // Посилання на колекцію посилок у Firestore
  // Отримання усіх посилок у геттері
  CollectionReference<Map<String, dynamic>> get _parcels =>
      _db.collection('parcels');

  // Посилання на колекцію історії статусів конкретної посилки
  CollectionReference<Map<String, dynamic>> _history(String parcelId) =>
      // Отримання вкладеної колекції історії статусів за ID посилки
      _parcels.doc(parcelId).collection('statusHistory');

  // Отримання посилок для конкретного вкласника у реальному часі з Firestore
  @override
  Stream<List<Parcel>> watchParcels(String ownerId) {
    return _parcels
        .where('ownerId', isEqualTo: ownerId)
        .snapshots()
        .map((snap) => snap.docs.map(_parcelFromDoc).toList());
  }

  // Отримання історії для конкретної посилки у реальному часі з Firestore
  @override
  Stream<List<StatusHistory>> watchStatusHistory(String parcelId) {
    return _history(parcelId)
        .orderBy('date')
        .snapshots()
        .map((snap) => snap.docs.map((d) => _historyFromMap(d.data())).toList());
  }

  // -------------- CRUD посилок --------------
  @override
  Future<String> addParcel(Parcel p) async {
    final ref = _parcels.doc();
    final batch = _db.batch();

    batch.set(ref, {
      ..._mutableFields(p),
      'ownerId': p.ownerId,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    batch.set(
      ref.collection('statusHistory').doc(),
      _historyToMap(StatusHistory(p.status, DateTime.now())),
    );

    await batch.commit();
    return ref.id;
  }

  @override
  Future<void> updateParcel(Parcel p, {StatusHistory? historyEntry}) async {
    final ref = _parcels.doc(p.id);
    final batch = _db.batch();
    batch.update(ref, {
      ..._mutableFields(p),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    if (historyEntry != null) {
      batch.set(ref.collection('statusHistory').doc(), _historyToMap(historyEntry));
    }
    await batch.commit();
  }

  @override
  Future<void> changeStatus(String parcelId, StatusHistory entry) async {
    final ref = _parcels.doc(parcelId);
    final batch = _db.batch();
    batch.update(ref, {
      'status': entry.status.name,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(ref.collection('statusHistory').doc(), _historyToMap(entry));
    await batch.commit();
  }

  @override
  Future<void> deleteParcel(String parcelId) async {
    final ref = _parcels.doc(parcelId);
    final history = await ref.collection('statusHistory').get();
    final batch = _db.batch();
    for (final d in history.docs) {
      batch.delete(d.reference);
    }
    batch.delete(ref);
    await batch.commit();
  }

  // -------------- Маппінг --------------

  Map<String, dynamic> _mutableFields(Parcel p) => {
    'title': p.title,
    'trackingNumber': p.trackingNumber,
    'carrier': p.carrier.name,
    'status': p.status.name,
    'date': Timestamp.fromDate(p.date),
    'sender': p.sender,
    'recipient': p.recipient,
    'note': p.note,
    'photoUrl': p.photoUrl,
  };

  Parcel _parcelFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data()!;
    DateTime ts(String key) =>
        (d[key] as Timestamp?)?.toDate() ?? DateTime.now();

    return Parcel(
      doc.id,
      d['ownerId'] as String,
      d['title'] as String? ?? '',
      d['trackingNumber'] as String? ?? '',
      _carrier(d['carrier']),
      _status(d['status']),
      ts('date'),
      d['sender'] as String? ?? '',
      d['recipient'] as String? ?? '',
      d['note'] as String? ?? '',
      ts('createdAt'),
      ts('updatedAt'),
      d['photoUrl'] as String?,
    );
  }

  Map<String, dynamic> _historyToMap(StatusHistory h) => {
    'status': h.status.name,
    'date': Timestamp.fromDate(h.date),
    'branch': h.branch,
  };

  StatusHistory _historyFromMap(Map<String, dynamic> d) => StatusHistory(
    _status(d['status']),
    (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
    d['branch'] as String?,
  );

  ParcelStatus _status(Object? v) => ParcelStatus.values.firstWhere(
        (s) => s.name == v,
    orElse: () => ParcelStatus.created,
  );

  ParcelCarrier _carrier(Object? v) => ParcelCarrier.values.firstWhere(
        (c) => c.name == v,
    orElse: () => ParcelCarrier.values.first,
  );
}
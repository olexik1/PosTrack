import 'package:mail_tracking_service/models/parcel.dart';
import 'package:mail_tracking_service/models/status_history.dart';

abstract class ParcelRepository {
  Stream<List<Parcel>> watchParcels(String ownerId);
  Stream<List<StatusHistory>> watchStatusHistory(String parcelId);
  Future<String> addParcel(Parcel parcel);
  Future<void> updateParcel(Parcel parcel, {StatusHistory? historyEntry});
  Future<void> changeStatus(String parcelId, StatusHistory entry);
  Future<void> deleteParcel(String parcelId);
}
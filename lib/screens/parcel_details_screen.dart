import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mail_tracking_service/widgets/change_status_dialog.dart';
import 'package:mail_tracking_service/widgets/delete_parcel_dialog.dart';
import 'package:mail_tracking_service/widgets/nav_textbutton.dart';
import 'package:mail_tracking_service/widgets/form_action_button.dart';
import 'package:mail_tracking_service/models/parcel_provider.dart';
import 'package:mail_tracking_service/models/parcel.dart';
import 'package:mail_tracking_service/models/parcel_status.dart';
import 'package:provider/provider.dart';
import 'package:mail_tracking_service/widgets/status_chip.dart';
import 'package:mail_tracking_service/widgets/info_field.dart';
import 'package:mail_tracking_service/theme/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:mail_tracking_service/widgets/parcel_photo_field.dart';
import 'package:mail_tracking_service/widgets/status_circle.dart';
import 'package:mail_tracking_service/widgets/async_body.dart';
import '../models/status_history.dart';
import '../widgets/app_snack_bar.dart';

class ParcelDetailsScreen extends StatefulWidget {
  final String previousDetailsRoute;
  final String parcelId;

  const ParcelDetailsScreen({
    super.key,
    required this.previousDetailsRoute,
    required this.parcelId,
  });

  @override
  State<ParcelDetailsScreen> createState() => _ParcelDetailsScreenState();
}

class _ParcelDetailsScreenState extends State<ParcelDetailsScreen> {
  bool _isDeleting = false;

  @override
  Widget build(BuildContext context) {
    final parcelProvider = context.watch<ParcelProvider>();
    final Parcel? parcel = parcelProvider.byId(widget.parcelId);

    Future<void> changeStatus(BuildContext context, Parcel parcel) async {
      final result = await showChangeStatusDialog(
        context,
        currentStatus: parcel.status,
      );

      if (result == null || !context.mounted) return;

      try {
        await context.read<ParcelProvider>().changeStatus(
          parcel.id,
          result.status,
          result.comment,
        );
      } catch (_) {
        if (!context.mounted) return;

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
              AppSnackBar.error('Не вдалося оновити статус. Спробуйте ще раз'));
      }
    }

    Future<void> deleteParcel(BuildContext context, Parcel parcel) async {
      final confirmed = await showDeleteParcelDialog(
        context,
        parcelTitle: parcel.title,
      );

      if (!confirmed || !context.mounted) return;

      setState(() {
        _isDeleting = true;
      });

      try {
        await context.read<ParcelProvider>().deleteParcel(parcel.id);

        if (context.mounted) context.go('/parcels');
      } catch (_) {
        if (!context.mounted) return;

        setState(() {
          _isDeleting = false;
        });

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            AppSnackBar.error('Не вдалося видалити посилку. Спробуйте ще раз'),
          );
      }
    }

    if (_isDeleting) {
      return const ColoredBox(
        color: Colors.white,
        child: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return AsyncBody(
        isLoading: parcelProvider.isLoading,
        error: parcelProvider.error,
        onRetry: parcelProvider.reload,
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: 16,
            horizontal: 48,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 24,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: NavTextButton(
                  destination: widget.previousDetailsRoute,
                  label: 'Назад до списку',
                  icon: Icons.arrow_back,
                  centered: false,
                  bold: true,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            parcel?.title ?? "Посилка без назви",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(
                          status: parcel?.status ?? ParcelStatus.created,
                        ),
                      ],
                    ),
                  ),
                  Row(
                    spacing: 8,
                    children: [
                      FormActionButton(
                        label: "Змінити статус",
                        onPressed: parcel == null || _isDeleting
                            ? null
                            : () => changeStatus(context, parcel),
                        fullWidth: false,
                        icon: Icons.access_time_outlined,
                      ),
                      FormActionButton(
                        label: "Редагувати",
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.link,
                        onPressed: parcel == null || _isDeleting
                            ? null
                            : () =>
                            context.go('/parcels/${widget.parcelId}/edit'),
                        fullWidth: false,
                        icon: Icons.edit_outlined,
                      ),
                      FormActionButton(
                        label: "Видалити",
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.error,
                        onPressed: parcel == null || _isDeleting
                            ? null
                            : () => deleteParcel(context, parcel),
                        fullWidth: false,
                        icon: Icons.delete_outline,
                      ),
                    ],
                  ),
                ],
              ),
              Row(
                spacing: 24,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 16,
                        children: [
                          Row(
                            spacing: 8,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.photoButton,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                    Icons.inventory_2_outlined,
                                    color: AppColors.link,
                                    size: 16
                                ),
                              ),
                              Text(
                                "Інформація про посилку",
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold
                                ),
                              ),
                            ],
                          ),
                          Column(
                            spacing: 8,
                            children: [
                              InfoField(
                                title: "Трек-номер (ТТН)",
                                info: parcel?.trackingNumber ?? "-",
                                copy: true,
                              ),
                              Row(
                                spacing: 8,
                                children: [
                                  Expanded(
                                    child: InfoField(
                                        title: "Служба доставки",
                                        info: parcel?.carrier.label ?? "-"
                                    ),
                                  ),
                                  Expanded(
                                    child: InfoField(
                                        title: "Дата створення",
                                        info: parcel != null
                                            ? DateFormat('d MMMM yyyy', 'uk')
                                            .format(parcel.date)
                                            : '-'
                                    ),
                                  )
                                ],
                              ),
                              Row(
                                spacing: 8,
                                children: [
                                  Expanded(child: InfoField(
                                      title: "Відправник",
                                      info: parcel?.sender ?? "-"
                                  )),
                                  Expanded(child: InfoField(
                                      title: "Одержувач",
                                      info: parcel?.recipient ?? "-"
                                  )),
                                ],
                              ),
                              InfoField(
                                  title: "Примітка",
                                  info: parcel?.note ?? "-"
                              ),
                              ParcelPhotoField(
                                photoUrl: parcel?.photoUrl,
                                readOnly: true,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 400,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 16,
                        children: [
                          Row(
                            spacing: 8,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: AppColors.photoButton,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                    Icons.show_chart,
                                    color: AppColors.link,
                                    size: 16
                                ),
                              ),
                              Text(
                                "Історія зміни статусів",
                                style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold
                                ),
                              ),
                            ],
                          ),

                          if (parcel != null)
                            StreamBuilder<List<StatusHistory>>(
                              stream: parcelProvider.historyOf(widget.parcelId),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                      child: CircularProgressIndicator());
                                }

                                if (snapshot.hasError) {
                                  return const Text(
                                      'Помилка завантаження історії');
                                }

                                final history = snapshot.data ?? [];

                                if (history.isEmpty) {
                                  return const Text('Історія статусів порожня');
                                }

                                return Column(
                                  children: [
                                    for (int i = 0; i < history.length; i++)
                                      IntrinsicHeight(
                                        child: Row(
                                          crossAxisAlignment: CrossAxisAlignment
                                              .stretch,
                                          children: [
                                            Column(
                                              children: [
                                                StatusCircle(
                                                  innerColor: history[i].status
                                                      .textColor,
                                                  outerColor: history[i].status
                                                      .backgroundColor,
                                                  big: i == 0,
                                                ),
                                                if (i != history.length - 1)
                                                  Expanded(
                                                    child: Container(
                                                      width: 2,
                                                      color: Colors.grey
                                                          .shade300,
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(width: 16),
                                            Expanded(
                                              child: Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 24),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment
                                                      .start,
                                                  children: [
                                                    Text(
                                                      history[i].status.label,
                                                      style: const TextStyle(
                                                        fontWeight: FontWeight
                                                            .bold,
                                                      ),
                                                    ),
                                                    Text(
                                                      DateFormat(
                                                          'd MMMM yyyy', 'uk')
                                                          .format(
                                                          history[i].date),
                                                    ),
                                                    if (history[i].branch !=
                                                        null &&
                                                        history[i].branch!
                                                            .isNotEmpty)
                                                      Text(history[i].branch!),
                                                  ],
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              DateFormat('HH:mm').format(
                                                  history[i].date),
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                );
                              },
                            )
                          else
                            const Text('Історія статусів недоступна'),


                        ],
                      ),
                    ),
                  )
                ],
              ),
            ],
          ),
        )
    );
  }
}
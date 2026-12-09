import 'package:flutter/material.dart';
import 'package:mail_tracking_service/theme/app_colors.dart';
import 'package:mail_tracking_service/widgets/form_action_button.dart';
import 'package:mail_tracking_service/widgets/counter_card.dart';
import 'package:mail_tracking_service/models/parcel_status.dart';
import 'package:mail_tracking_service/widgets/parcel_card.dart';
import 'package:mail_tracking_service/models/parcel_provider.dart';
import 'package:mail_tracking_service/widgets/search_field.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:mail_tracking_service/widgets/async_body.dart';
// import 'package:sentry/sentry.dart';
import 'package:mail_tracking_service/config/app_config.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final parcelProvider = context.watch<ParcelProvider>();

    return AsyncBody(
        isLoading: parcelProvider.isLoading,
        error: parcelProvider.error,
        onRetry: parcelProvider.reload,
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: 48,
              vertical: 24,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 24,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      "Головна",
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppConfig.isProd
                            ? Colors.green.withValues(alpha: 0.15)
                            : Colors.orange.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: AppConfig.isProd ? Colors.green : Colors.orange,
                        ),
                      ),
                      child: Text(
                        AppConfig.appEnv.toUpperCase(),
                        style: TextStyle(
                          color: AppConfig.isProd
                              ? Colors.green.shade800
                              : Colors.orange.shade800,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                        width: 300,
                        child: SearchField(
                            value: parcelProvider.searchQuery,
                            onChanged: parcelProvider.setSearchQuery,
                            onSubmitted: (_) => context.go('/parcels'),
                            color: Colors.white,
                            hintColor: AppColors.parcelInput
                        )
                    ),
                    const SizedBox(width: 8),
                    SizedBox(height: 48,
                      child: FormActionButton(
                        label: "Додати посилку",
                        onPressed: () => context.go('/parcels/new'),
                        fullWidth: false,
                        icon: Icons.add_outlined,
                      ),
                    ),
                  ],
                ),
                Column(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "СТАТУС ДОСТАВКИ",
                      style: TextStyle(
                        color: AppColors.hint,
                        fontSize: 12,
                      ),
                    ),
                    Row(
                      spacing: 8,
                      children: [
                        for(final s in ParcelStatus.values) ...[
                          Expanded(
                            child: CounterCard(
                              status: s,
                              count: parcelProvider.countByStatus(s),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                Text(
                  "Останні посилки",
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SingleChildScrollView(
                  child: Column(
                    spacing: 8,
                    children: [
                      for (final p in parcelProvider.recentParcels(3)) ParcelCard(parcel: p,
                        onDetails: () {
                          context.go('/parcels/${p.id}');
                        },
                      ),
                    ],
                  ),
                )
              ],
            ),
          ),
        )
    );
  }
}
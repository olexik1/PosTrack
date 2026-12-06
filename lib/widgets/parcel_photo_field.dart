import 'dart:typed_data';
import 'package:flutter/material.dart';

class ParcelPhotoField extends StatelessWidget {
  final String? photoUrl;
  final Uint8List? selectedBytes;
  final VoidCallback? onAdd;
  final VoidCallback? onRemove;
  final bool readOnly;

  const ParcelPhotoField({
    super.key,
    this.photoUrl,
    this.selectedBytes,
    this.onAdd,
    this.onRemove,
    this.readOnly = false,
  });

  bool get _hasPhoto =>
      selectedBytes != null ||
          (photoUrl != null && photoUrl!.isNotEmpty);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Фото посилки або квитанції',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 12),

        if (_hasPhoto)
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: 250,
                maxWidth: 500,
              ),
              child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: selectedBytes != null
                      ? Image.memory(
                    selectedBytes!,
                    fit: BoxFit.contain,
                  )
                      : Image.network(
                    photoUrl!,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;

                      return const SizedBox(
                        height: 150,
                        child: Center(
                          child: CircularProgressIndicator(),
                        ),
                      );
                    },
                    errorBuilder: (context, error, stackTrace) {
                      return const SizedBox(
                        height: 150,
                        child: Center(
                          child: Icon(Icons.broken_image_outlined, size: 48),
                        ),
                      );
                    },
                  ),
              ),
            )
          )
        else
          Container(
            width: double.infinity,
            height: 150,
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(12),
              color: Colors.grey.shade50,
            ),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_a_photo_outlined,
                  size: 36,
                  color: Colors.grey,
                ),
                SizedBox(height: 8),
                Text(
                  'Фото не додано',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          ),

        if (!readOnly) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              TextButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(_hasPhoto ? 'Замінити фото' : 'Додати фото'),
              ),
              if (_hasPhoto && onRemove != null)
                TextButton.icon(
                  onPressed: onRemove,
                  icon: const Icon(Icons.delete_outline),
                  label: const Text('Видалити'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.red,
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

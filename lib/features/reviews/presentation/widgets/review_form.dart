import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/app_failure.dart';
import '../../domain/entities/review.dart';

class ReviewForm extends StatefulWidget {
  const ReviewForm({super.key, this.review, required this.onSave});

  final Review? review;
  final Future<void> Function(ReviewDraft) onSave;

  @override
  State<ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<ReviewForm> {
  final _form = GlobalKey<FormState>();
  late final _text = TextEditingController(text: widget.review?.text);
  late int? _foodRating = widget.review?.foodRating;
  late int? _packagingRating = widget.review?.packagingRating;
  ({String name, String contentType, List<int> bytes})? _photo;
  bool _removePhoto = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final extension = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png'].contains(extension) ||
          await file.length() > 5 * 1024 * 1024) {
        throw const AppFailure(
          'Pilih foto JPG atau PNG berukuran maksimal 5 MiB.',
        );
      }
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      _photo = (
        name: file.name,
        contentType: extension == 'png' ? 'image/png' : 'image/jpeg',
        bytes: bytes,
      );
      _removePhoto = false;
    } catch (error) {
      if (mounted) {
        _error = error is AppFailure
            ? error.message
            : 'Foto tidak dapat dibuka.';
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onSave(
        ReviewDraft(
          foodRating: _foodRating!,
          packagingRating: _packagingRating!,
          text: _text.text.trim(),
          photo: _photo,
          removePhoto: _removePhoto,
        ),
      );
      if (mounted) Navigator.pop(context);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = error is AppFailure && error.fieldErrors.isNotEmpty
            ? error.fieldErrors.values.join('\n')
            : error.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingPhoto = widget.review?.photoUrl != null;
    final withPhoto = _photo != null || (hasExistingPhoto && !_removePhoto);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.review == null ? 'Tulis review' : 'Edit review'),
        content: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _rating(
                'Food taste',
                _foodRating,
                (value) => _foodRating = value,
              ),
              const SizedBox(height: 12),
              _rating(
                'Sustainable packaging',
                _packagingRating,
                (value) => _packagingRating = value,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _text,
                enabled: !_busy,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                decoration: const InputDecoration(labelText: 'Isi review'),
                maxLines: 3,
                maxLength: 500,
                validator: (value) {
                  final text = value?.trim() ?? '';
                  if (text.isEmpty) return 'Isi review wajib diisi.';
                  if (text.runes.length > 500) return 'Maksimal 500 karakter.';
                  return null;
                },
              ),
              if (withPhoto)
                Text(
                  _photo?.name ?? 'Foto terlampir',
                  overflow: TextOverflow.ellipsis,
                ),
              Wrap(
                children: [
                  TextButton.icon(
                    onPressed: _busy ? null : _pickPhoto,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: Text(withPhoto ? 'Ganti foto' : 'Pilih foto'),
                  ),
                  if (withPhoto)
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => setState(() {
                              _photo = null;
                              _removePhoto = hasExistingPhoto;
                            }),
                      child: const Text('Hapus foto'),
                    ),
                ],
              ),
              if (_error case final message?)
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (_busy) const LinearProgressIndicator(),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Widget _rating(String label, int? initial, ValueChanged<int?> onChanged) =>
      DropdownButtonFormField<int>(
        isExpanded: true,
        initialValue: initial,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        decoration: InputDecoration(labelText: label),
        items: [
          for (var rating = 1; rating <= 5; rating++)
            DropdownMenuItem(value: rating, child: Text('$rating / 5')),
        ],
        onChanged: _busy ? null : onChanged,
        validator: (rating) => rating == null ? 'Pilih rating 1–5.' : null,
      );
}

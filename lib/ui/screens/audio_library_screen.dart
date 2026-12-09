import 'package:material_ui/material_ui.dart';

import '../../models/audio_track.dart';
import '../../state/sakina_controller.dart';

/// Audio Library screen where users preview, download for offline playback,
/// and import their own MP3/WAV files for Adhan, Prayer-Time Adhkar, and Repeating Dhikr.
class AudioLibraryScreen extends StatefulWidget {
  const AudioLibraryScreen({
    super.key,
    required this.controller,
  });

  final SakinaController controller;

  @override
  State<AudioLibraryScreen> createState() => _AudioLibraryScreenState();
}

class _AudioLibraryScreenState extends State<AudioLibraryScreen> {
  AudioCategory _selectedCategory = AudioCategory.adhan;

  @override
  Widget build(BuildContext context) {
    final tracks = widget.controller.tracksForCategory(_selectedCategory);
    final scheme = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        // Category Filter Row
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: AudioCategory.values.map((cat) {
              return Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(cat.arabicTitle),
                  selected: cat == _selectedCategory,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),

        // Import Custom Audio Button
        FilledButton.tonalIcon(
          onPressed: () => _handleImportAudio(context),
          icon: const Icon(Icons.upload_file),
          label: Text('إضافة ملف MP3/WAV من جهازك إلى «${_selectedCategory.arabicTitle}»'),
        ),
        const SizedBox(height: 12),

        // Audio Track List
        ...tracks.map((track) {
          final isPlaying = widget.controller.playingTrackId == track.id;
          final isDownloading = widget.controller.isDownloadingTrack(track.id);
          final hasRemote =
              track.downloadUrl != null && track.downloadUrl!.isNotEmpty;
          final isDownloaded =
              track.localFilePath != null && track.localFilePath!.isNotEmpty;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: isPlaying ? scheme.primary : scheme.outlineVariant,
                width: isPlaying ? 1.8 : 1,
              ),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              leading: IconButton.filledTonal(
                onPressed: () {
                  if (isPlaying) {
                    widget.controller.stopAudio();
                  } else {
                    widget.controller.playTrack(track);
                  }
                },
                icon: Icon(isPlaying ? Icons.stop : Icons.play_arrow),
                tooltip: isPlaying ? 'إيقاف' : 'تشغيل تجريبي',
              ),
              title: Text(
                track.titleAr,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(track.subtitleAr, style: const TextStyle(fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(
                    track.isUserCustom
                        ? 'ملف مخصص من جهازك ✓'
                        : (isDownloaded
                            ? 'تم التحميل — يعمل أوفلاين ✓'
                            : (track.isBuiltIn
                                ? 'مدمج — يعمل أوفلاين ✓'
                                : 'اضغط زر التحميل لحفظ صوت المؤذن أوفلاين')),
                    style: TextStyle(
                      fontSize: 11.5,
                      color: (isDownloaded || track.isBuiltIn || track.isUserCustom)
                          ? Colors.green.shade700
                          : scheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasRemote && !isDownloaded)
                    isDownloading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            onPressed: () async {
                              final ok = await widget.controller
                                  .downloadAudioTrack(track);
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      ok
                                          ? 'تم تحميل «${track.titleAr}» بنجاح وسيعمل أوفلاين ✓'
                                          : 'تعذر التحميل الآن — يمكنك إضافة ملف MP3 مباشرة من جهازك',
                                    ),
                                  ),
                                );
                              }
                            },
                            icon: const Icon(Icons.download_rounded),
                            tooltip: 'تحميل الصوت أوفلاين',
                          ),
                  if (track.isUserCustom)
                    IconButton(
                      onPressed: () =>
                          widget.controller.deleteCustomAudioTrack(track.id),
                      icon: const Icon(Icons.delete_outline),
                      tooltip: 'حذف الملف المخصص',
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Future<void> _handleImportAudio(BuildContext context) async {
    final imported = await widget.controller.importCustomAudioTrack(
      category: _selectedCategory,
    );
    if (imported != null) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('تمت إضافة «${imported.titleAr}» إلى المكتبة ✓')),
        );
      }
      return;
    }

    if (!context.mounted) return;
    final titleCtrl = TextEditingController();
    final pathCtrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            title: const Text('إضافة ملف صوتي محلي (MP3/WAV)'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'اسم الصوت (مثلاً: أذان الشيخ عبد الباسط)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: pathCtrl,
                  textDirection: TextDirection.ltr,
                  decoration: const InputDecoration(
                    labelText: 'مسار الملف على الجهاز (.mp3 / .wav)',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogCtx).pop(),
                child: const Text('إلغاء'),
              ),
              FilledButton(
                onPressed: () {
                  if (titleCtrl.text.trim().isNotEmpty &&
                      pathCtrl.text.trim().isNotEmpty) {
                    widget.controller.addCustomAudioPath(
                      titleAr: titleCtrl.text,
                      localPath: pathCtrl.text,
                      category: _selectedCategory,
                    );
                    Navigator.of(dialogCtx).pop();
                  }
                },
                child: const Text('إضافة للمكتبة'),
              ),
            ],
          ),
        );
      },
    );
  }
}

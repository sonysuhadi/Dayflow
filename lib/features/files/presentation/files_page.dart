
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/file_service.dart';

class FilesPage extends StatefulWidget {
  const FilesPage({super.key});

  @override
  State<FilesPage> createState() => _FilesPageState();
}

class _FilesPageState extends State<FilesPage> {
  final FileService _fileService = FileService();
  final TextEditingController _searchController = TextEditingController();

  List<DayFlowFile> _files = [];
  bool _loading = true;
  bool _uploading = false;
  String _searchQuery = '';

  static const Color primary = Color(0xFF2563EB);
  static const Color lightBackground = Color(0xFFF8FAFC);

  Color get _backgroundColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF0F172A)
          : lightBackground;

  Color get _cardColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF1E293B)
          : Colors.white;

  Color get _textColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF0F172A);

  Color get _secondaryColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF94A3B8)
          : const Color(0xFF64748B);

  Color get _borderColor =>
      Theme.of(context).brightness == Brightness.dark
          ? const Color(0xFF334155)
          : const Color(0xFFE2E8F0);

  @override
  void initState() {
    super.initState();
    _loadFiles();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadFiles() async {
    if (mounted) {
      setState(() => _loading = true);
    }

    try {
      final files = await _fileService.getFiles();

      if (!mounted) return;

      setState(() {
        _files = files;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Gagal memuat file: $e', isError: true);
    }
  }

  Future<void> _uploadFile() async {
    if (_uploading) return;

    try {
      const typeGroup = XTypeGroup(
        label: 'All files',
        extensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'ppt',
          'pptx',
          'txt',
          'csv',
          'jpg',
          'jpeg',
          'png',
          'gif',
          'zip',
          'rar',
          'mp4',
          'mp3',
        ],
      );

      final selectedFile = await openFile(
        acceptedTypeGroups: [typeGroup],
      );

      if (selectedFile == null) return;
      if (!mounted) return;

      setState(() => _uploading = true);

      await _fileService.uploadFile(selectedFile);

      if (!mounted) return;

      await _loadFiles();

      if (!mounted) return;

      _showMessage('File berhasil diunggah');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Upload gagal: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() => _uploading = false);
      }
    }
  }

  Future<void> _downloadFile(DayFlowFile file) async {
    try {
      final downloadUrl = await _fileService.getDownloadUrl(file);
      final uri = Uri.parse(downloadUrl);

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!opened && mounted) {
        _showMessage('Tidak dapat membuka file', isError: true);
      }
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal membuka file: $e', isError: true);
    }
  }

  Future<void> _deleteFile(DayFlowFile file) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus file?'),
          content: Text(
            'File "${file.name}" akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _fileService.deleteFile(file);

      if (!mounted) return;

      setState(() {
        _files.removeWhere((item) => item.id == file.id);
      });

      _showMessage('File berhasil dihapus');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus file: $e', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.red.shade700 : null,
      ),
    );
  }

  List<DayFlowFile> get _filteredFiles {
    if (_searchQuery.trim().isEmpty) return _files;

    return _files.where((file) {
      return file.name.toLowerCase().contains(
            _searchQuery.toLowerCase(),
          );
    }).toList();
  }

  IconData _fileIcon(String mimeType, String name) {
    final extension = name.split('.').last.toLowerCase();

    if (mimeType.contains('pdf') || extension == 'pdf') {
      return Icons.picture_as_pdf_rounded;
    }

    if (mimeType.contains('image') ||
        ['jpg', 'jpeg', 'png', 'gif'].contains(extension)) {
      return Icons.image_rounded;
    }

    if (mimeType.contains('video') || extension == 'mp4') {
      return Icons.video_file_rounded;
    }

    if (mimeType.contains('audio') || extension == 'mp3') {
      return Icons.audio_file_rounded;
    }

    if (['doc', 'docx'].contains(extension)) {
      return Icons.description_rounded;
    }

    if (['xls', 'xlsx', 'csv'].contains(extension)) {
      return Icons.table_chart_rounded;
    }

    if (['ppt', 'pptx'].contains(extension)) {
      return Icons.slideshow_rounded;
    }

    if (['zip', 'rar'].contains(extension)) {
      return Icons.folder_zip_rounded;
    }

    return Icons.insert_drive_file_rounded;
  }

  Color _fileColor(String mimeType, String name) {
    final extension = name.split('.').last.toLowerCase();

    if (mimeType.contains('pdf') || extension == 'pdf') {
      return const Color(0xFFEF4444);
    }

    if (mimeType.contains('image') ||
        ['jpg', 'jpeg', 'png', 'gif'].contains(extension)) {
      return const Color(0xFF8B5CF6);
    }

    if (['doc', 'docx'].contains(extension)) {
      return const Color(0xFF2563EB);
    }

    if (['xls', 'xlsx', 'csv'].contains(extension)) {
      return const Color(0xFF16A34A);
    }

    if (['ppt', 'pptx'].contains(extension)) {
      return const Color(0xFFF97316);
    }

    if (['zip', 'rar'].contains(extension)) {
      return const Color(0xFFD97706);
    }

    return const Color(0xFF64748B);
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }

    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final files = _filteredFiles;

    return Scaffold(
      backgroundColor: _backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadFiles,
          color: primary,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _buildHeader(),
                    const SizedBox(height: 24),
                    _buildStorageCard(),
                    const SizedBox(height: 30),
                    _buildFilesHeader(),
                    const SizedBox(height: 16),
                    _buildSearchField(),
                    const SizedBox(height: 18),
                    if (_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 60),
                        child: Center(
                          child: CircularProgressIndicator(
                            color: primary,
                          ),
                        ),
                      )
                    else if (files.isEmpty)
                      _buildEmptyState()
                    else
                      ...files.map(_buildFileCard),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'File Vault',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  color: _textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Simpan dan kelola file kamu dengan mudah.',
                style: TextStyle(
                  fontSize: 13,
                  color: _secondaryColor,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _loadFiles,
          tooltip: 'Refresh',
          icon: Icon(
            Icons.refresh_rounded,
            color: _secondaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildStorageCard() {
    final totalSize = _files.fold<int>(
      0,
      (total, file) => total + file.size,
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF2563EB),
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: primary.withValues(alpha: 0.20),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.cloud_rounded,
                color: Colors.white,
                size: 23,
              ),
              const SizedBox(width: 9),
              Text(
                'Cloud Storage',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            _formatSize(totalSize),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 29,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.7,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${_files.length} file tersimpan',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: 0,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.25),
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Penyimpanan cloud pribadi',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilesHeader() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'My Files',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              color: _textColor,
            ),
          ),
        ),
        FilledButton.icon(
          onPressed: _uploading ? null : _uploadFile,
          icon: _uploading
              ? const SizedBox(
                  width: 15,
                  height: 15,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.add_rounded, size: 18),
          label: Text(_uploading ? 'Uploading' : 'Upload'),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 11,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchField() {
    return TextField(
      controller: _searchController,
      onChanged: (value) {
        setState(() => _searchQuery = value);
      },
      style: TextStyle(color: _textColor),
      decoration: InputDecoration(
        hintText: 'Cari file...',
        hintStyle: TextStyle(color: _secondaryColor),
        prefixIcon: Icon(
          Icons.search_rounded,
          color: _secondaryColor,
        ),
        filled: true,
        fillColor: _cardColor,
        contentPadding: const EdgeInsets.symmetric(vertical: 15),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: _borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
    );
  }

  Widget _buildFileCard(DayFlowFile file) {
    // mimeType bersifat nullable, jadi gunakan string kosong jika null.
    final mimeType = file.mimeType ?? '';
    final color = _fileColor(mimeType, file.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              _fileIcon(mimeType, file.name),
              color: color,
              size: 25,
            ),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _textColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatSize(file.size)}  •  ${_formatDate(file.createdAt)}',
                  style: TextStyle(
                    color: _secondaryColor,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Pilihan file',
            icon: Icon(
              Icons.more_vert_rounded,
              color: _secondaryColor,
            ),
            color: _cardColor,
            onSelected: (value) {
              if (value == 'download') {
                _downloadFile(file);
              } else if (value == 'delete') {
                _deleteFile(file);
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'download',
                child: Row(
                  children: [
                    Icon(Icons.download_rounded, size: 19),
                    SizedBox(width: 10),
                    Text('Download'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: Colors.red.shade400,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Hapus',
                      style: TextStyle(
                        color: Colors.red.shade400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 25,
        vertical: 42,
      ),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSearching
                  ? Icons.search_off_rounded
                  : Icons.folder_open_rounded,
              size: 32,
              color: primary,
            ),
          ),
          const SizedBox(height: 17),
          Text(
            isSearching ? 'File tidak ditemukan' : 'Belum ada file',
            style: TextStyle(
              color: _textColor,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            isSearching
                ? 'Coba gunakan kata kunci lain.'
                : 'Mulai simpan dokumen dan file kamu di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _secondaryColor,
              fontSize: 12,
            ),
          ),
          if (!isSearching) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _uploading ? null : _uploadFile,
              icon: const Icon(Icons.cloud_upload_outlined),
              label: const Text('Upload File'),
              style: FilledButton.styleFrom(
                backgroundColor: primary,
                foregroundColor: Colors.white,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

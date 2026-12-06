import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/dayflow_theme.dart';
import '../../../core/widgets/dayflow_widgets.dart';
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
  List<DayFlowFolder> _folders = [];
  bool _loading = true;
  bool _uploading = false;
  String _searchQuery = '';
  String? _currentFolderId;

  static const Color primary = Color(0xFF2563EB);

  // Samakan dengan warna scaffold utama supaya header dan body menyatu.
  Color get _backgroundColor => Theme.of(context).scaffoldBackgroundColor;

  Color get _cardColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF1E293B)
      : Colors.white;

  Color get _textColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFF1F5F9)
      : const Color(0xFF0F172A);

  Color get _secondaryColor => Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF94A3B8)
      : const Color(0xFF64748B);

  Color get _borderColor => Theme.of(context).brightness == Brightness.dark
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
      final folders = await _fileService.getFolders();

      if (!mounted) return;

      setState(() {
        _files = files;
        _folders = folders;

        if (_currentFolderId != null &&
            !folders.any((folder) => folder.id == _currentFolderId)) {
          _currentFolderId = null;
        }

        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => _loading = false);
      _showMessage('Gagal memuat file: $e', isError: true);
    }
  }

  Future<void> _reorderFiles(int oldIndex, int newIndex) async {
    if (_searchQuery.trim().isNotEmpty) return;

    final folderId = _currentFolderId ?? '';
    final indices = <int>[];

    for (var i = 0; i < _files.length; i++) {
      if (_files[i].folderId == folderId) indices.add(i);
    }

    if (oldIndex < 0 || oldIndex >= indices.length) return;

    if (newIndex < 0 || newIndex >= indices.length) return;
    if (newIndex == oldIndex) return;

    final ordered = [for (final index in indices) _files[index]];
    final moved = ordered.removeAt(oldIndex);
    ordered.insert(newIndex, moved);

    setState(() {
      for (var i = 0; i < indices.length; i++) {
        _files[indices[i]] = ordered[i];
      }
    });

    try {
      await _fileService.reorderFiles(ordered);
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menyimpan urutan file: $e', isError: true);
      await _loadFiles();
    }
  }

  Future<void> _uploadFile() async {
    if (_uploading) return;

    try {
      const typeGroup = XTypeGroup(
        label: 'Semua file',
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

      await _fileService.uploadFile(
        selectedFile,
        folderId: _currentFolderId,
      );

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

  DayFlowFolder? get _currentFolder {
    if (_currentFolderId == null) return null;

    for (final folder in _folders) {
      if (folder.id == _currentFolderId) return folder;
    }

    return null;
  }

  List<DayFlowFile> get _currentFiles {
    final folderId = _currentFolderId ?? '';

    return _files.where((file) => file.folderId == folderId).toList();
  }

  List<DayFlowFile> get _filteredFiles {
    final files = _currentFiles;

    if (_searchQuery.trim().isEmpty) return files;

    final query = _searchQuery.toLowerCase();

    return files
        .where((file) => file.name.toLowerCase().contains(query))
        .toList();
  }

  List<DayFlowFolder> get _filteredFolders {
    if (_currentFolderId != null) return const [];

    if (_searchQuery.trim().isEmpty) return _folders;

    final query = _searchQuery.toLowerCase();

    return _folders
        .where((folder) => folder.name.toLowerCase().contains(query))
        .toList();
  }

  int _fileCountInFolder(String folderId) {
    return _files.where((file) => file.folderId == folderId).length;
  }

  void _openFolder(DayFlowFolder folder) {
    setState(() {
      _currentFolderId = folder.id;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  void _closeFolder() {
    setState(() {
      _currentFolderId = null;
      _searchQuery = '';
      _searchController.clear();
    });
  }

  Future<String?> _promptFolderName({
    required String title,
    required String actionLabel,
    String initialValue = '',
  }) {
    String value = initialValue;

    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(title),
          content: TextFormField(
            initialValue: initialValue,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (text) => value = text,
            onFieldSubmitted: (text) {
              final trimmed = text.trim();

              if (trimmed.isNotEmpty) {
                Navigator.pop(dialogContext, trimmed);
              }
            },
            decoration: const InputDecoration(
              hintText: 'Nama folder',
              prefixIcon: Icon(Icons.folder_outlined),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, value.trim()),
              child: Text(actionLabel),
            ),
          ],
        );
      },
    );
  }

  Future<void> _createFolder() async {
    final name = await _promptFolderName(
      title: 'Folder baru',
      actionLabel: 'Buat',
    );

    if (name == null || name.isEmpty || !mounted) return;

    final exists = _folders.any(
      (folder) => folder.name.toLowerCase() == name.toLowerCase(),
    );

    if (exists) {
      _showMessage('Folder dengan nama itu sudah ada.', isError: true);
      return;
    }

    try {
      final folder = await _fileService.createFolder(name);

      if (!mounted) return;

      // Langsung buka folder baru supaya user bisa upload ke dalamnya.
      setState(() {
        _currentFolderId = folder.id;
        _searchQuery = '';
        _searchController.clear();
      });

      await _loadFiles();

      if (!mounted) return;

      _showMessage('Folder "$name" berhasil dibuat');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal membuat folder: $e', isError: true);
    }
  }

  Future<void> _renameFolder(DayFlowFolder folder) async {
    final name = await _promptFolderName(
      title: 'Ganti nama folder',
      actionLabel: 'Simpan',
      initialValue: folder.name,
    );

    if (name == null || name.isEmpty || name == folder.name || !mounted) {
      return;
    }

    try {
      await _fileService.renameFolder(folder, name);

      if (!mounted) return;

      await _loadFiles();

      if (!mounted) return;

      _showMessage('Nama folder diperbarui');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal mengganti nama folder: $e', isError: true);
    }
  }

  Future<void> _deleteFolder(DayFlowFolder folder) async {
    final fileCount = _fileCountInFolder(folder.id);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus folder?'),
          content: Text(
            fileCount == 0
                ? 'Folder "${folder.name}" akan dihapus.'
                : 'Folder "${folder.name}" dan $fileCount file di dalamnya '
                    'akan dihapus secara permanen.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _fileService.deleteFolder(folder);

      if (!mounted) return;

      if (_currentFolderId == folder.id) {
        _currentFolderId = null;
      }

      await _loadFiles();

      if (!mounted) return;

      _showMessage('Folder berhasil dihapus');
    } catch (e) {
      if (!mounted) return;
      _showMessage('Gagal menghapus folder: $e', isError: true);
    }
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
    final folders = _filteredFolders;
    final canReorder = !_loading && _searchQuery.trim().isEmpty;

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
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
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
                    else if (files.isEmpty && folders.isEmpty)
                      _buildEmptyState()
                    else if (folders.isNotEmpty) ...[
                      ...folders.map(_buildFolderCard),
                      if (files.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        _buildSectionLabel('File'),
                      ],
                    ],
                  ]),
                ),
              ),
              if (!_loading && files.isNotEmpty)
                SliverPadding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  sliver: SliverReorderableList(
                    itemCount: files.length,
                    onReorderItem: canReorder ? _reorderFiles : (_, __) {},
                    itemBuilder: (context, index) {
                      return _buildFileCard(
                        files[index],
                        reorderIndex: canReorder ? index : null,
                      );
                    },
                  ),
                ),
              const SliverToBoxAdapter(
                child: SizedBox(height: 130),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return DayFlowPageHeader(
      title: 'Penyimpanan File',
      subtitle: 'Simpan dan kelola file kamu dengan mudah.',
      trailing: IconButton(
        onPressed: _loadFiles,
        tooltip: 'Muat ulang',
        icon: const Icon(
          Icons.refresh_rounded,
          color: DayFlowColors.primary,
        ),
      ),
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
        gradient: DayFlowGradients.primary,
        borderRadius: BorderRadius.circular(22),
        boxShadow: DayFlowShadows.primary,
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
                'Penyimpanan Cloud',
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
          Container(
            height: 6,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.95),
                  const Color(0xFFE9D5FF),
                  const Color(0xFFC4B5FD),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 13,
                color: Colors.white.withValues(alpha: 0.75),
              ),
              const SizedBox(width: 6),
              Text(
                'Penyimpanan cloud pribadi',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildFilesHeader() {
    final folder = _currentFolder;
    final isInsideFolder = folder != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (isInsideFolder) ...[
              IconButton(
                onPressed: _closeFolder,
                tooltip: 'Kembali',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: _textColor,
                ),
              ),
              const SizedBox(width: 2),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder?.name ?? 'File Saya',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: _textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isInsideFolder
                        ? '${_currentFiles.length} file di folder ini'
                        : '${_files.length} file • ${_folders.length} folder',
                    style: TextStyle(
                      color: _secondaryColor,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            if (!isInsideFolder) ...[
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _createFolder,
                  icon: const Icon(
                    Icons.create_new_folder_outlined,
                    size: 18,
                  ),
                  label: const Text('Folder'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textColor,
                    side: BorderSide(color: _borderColor),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: FilledButton.icon(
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
                    : const Icon(
                        Icons.cloud_upload_outlined,
                        size: 18,
                      ),
                label: Text(_uploading ? 'Mengunggah' : 'Unggah'),
                style: FilledButton.styleFrom(
                  backgroundColor: primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          color: _secondaryColor,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildFolderCard(DayFlowFolder folder) {
    final count = _fileCountInFolder(folder.id);
    const folderColor = Color(0xFFF59E0B);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openFolder(folder),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: folderColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.folder_rounded,
                    color: folderColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        folder.name,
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
                        '$count file',
                        style: TextStyle(
                          color: _secondaryColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Pilihan folder',
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: _secondaryColor,
                  ),
                  color: _cardColor,
                  onSelected: (value) {
                    if (value == 'rename') {
                      _renameFolder(folder);
                    } else if (value == 'delete') {
                      _deleteFolder(folder);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'rename',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 19),
                          SizedBox(width: 10),
                          Text('Ganti nama'),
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
          ),
        ),
      ),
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
        hintText: 'Cari folder atau file...',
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

  Widget _buildFileCard(DayFlowFile file, {int? reorderIndex}) {
    // mimeType bersifat nullable, jadi gunakan string kosong jika null.
    final mimeType = file.mimeType ?? '';
    final color = _fileColor(mimeType, file.name);

    return KeyedSubtree(
      key: ValueKey('file-${file.id}'),
      child: Container(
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
            if (reorderIndex != null)
              ReorderableDragStartListener(
                index: reorderIndex,
                child: Semantics(
                  label: 'Geser untuk mengatur urutan',
                  child: Container(
                    width: 30,
                    height: 44,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.drag_indicator_rounded,
                      size: 20,
                      color: _secondaryColor,
                    ),
                  ),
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
                      Text('Unduh'),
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
      ),
    );
  }

  Widget _buildEmptyState() {
    final isSearching = _searchQuery.trim().isNotEmpty;
    final isInsideFolder = _currentFolderId != null;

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
            isSearching
                ? 'Tidak ditemukan'
                : isInsideFolder
                    ? 'Folder ini masih kosong'
                    : 'Belum ada file',
            textAlign: TextAlign.center,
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
                : isInsideFolder
                    ? 'Upload file untuk menyimpannya di folder ini.'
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
              label: Text(
                isInsideFolder ? 'Unggah ke folder ini' : 'Unggah File',
              ),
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

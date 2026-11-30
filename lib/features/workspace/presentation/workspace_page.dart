
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/workspace_service.dart';
import 'shared_tasks_page.dart';
import 'workspace_chat_page.dart';

class WorkspacePage extends StatefulWidget {
  const WorkspacePage({super.key});

  @override
  State<WorkspacePage> createState() => _WorkspacePageState();
}

class _WorkspacePageState extends State<WorkspacePage> {
  final WorkspaceService _service = WorkspaceService();

  static const Color primary = Color(0xFF2563EB);
  static const Color secondary = Color(0xFF3B82F6);

  bool get isDark =>
      Theme.of(context).brightness == Brightness.dark;

  Color get surface =>
      isDark ? const Color(0xFF1E293B) : Colors.white;

  Color get border => isDark
      ? Colors.white.withValues(alpha: 0.07)
      : const Color(0xFFE8EDF4);

  Color get muted =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // CREATE WORKSPACE
  // ============================================================

  Future<void> _showCreateDialog() async {
    final nameController = TextEditingController();
    final descriptionController = TextEditingController();

    bool loading = false;

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              final dark =
                  Theme.of(context).brightness == Brightness.dark;

              final sheetColor = dark
                  ? const Color(0xFF172033)
                  : Colors.white;

              return Container(
                padding: EdgeInsets.fromLTRB(
                  22,
                  12,
                  22,
                  22 + MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: sheetColor,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: muted.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),

                      Row(
                        children: [
                          _IconBox(
                            icon: Icons.create_new_folder_rounded,
                            color: primary,
                          ),
                          const SizedBox(width: 13),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Create Workspace',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  'Build a space for your team.',
                                  style: TextStyle(
                                    color: Color(0xFF64748B),
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: loading
                                ? null
                                : () => Navigator.pop(sheetContext),
                            icon: const Icon(Icons.close_rounded),
                          ),
                        ],
                      ),

                      const SizedBox(height: 26),

                      const _FormLabel(
                        title: 'Workspace name',
                        subtitle: 'Give your workspace a name.',
                      ),
                      const SizedBox(height: 10),

                      _ModernTextField(
                        controller: nameController,
                        hint: 'e.g. Project DayFlow',
                        icon: Icons.drive_file_rename_outline_rounded,
                      ),

                      const SizedBox(height: 22),

                      const _FormLabel(
                        title: 'Description',
                        subtitle: 'Tell members what this workspace is for.',
                      ),
                      const SizedBox(height: 10),

                      _ModernTextField(
                        controller: descriptionController,
                        hint: 'Write a short description...',
                        icon: Icons.notes_rounded,
                        maxLines: 3,
                      ),

                      const SizedBox(height: 28),

                      _PrimaryButton(
                        label: 'Create Workspace',
                        icon: Icons.add_rounded,
                        loading: loading,
                        onPressed: () async {
                          if (nameController.text.trim().isEmpty) {
                            _message('Nama Workspace wajib diisi.');
                            return;
                          }

                          setSheetState(() => loading = true);

                          try {
                            final code =
                                await _service.createWorkspace(
                              name: nameController.text.trim(),
                              description:
                                  descriptionController.text.trim(),
                            );

                            if (!sheetContext.mounted) return;

                            Navigator.pop(sheetContext);
                            _message(
                              'Workspace berhasil dibuat. Kode: $code',
                            );
                          } catch (e) {
                            if (!sheetContext.mounted) return;

                            setSheetState(() => loading = false);
                            _message(
                              e.toString().replaceFirst(
                                    'Exception: ',
                                    '',
                                  ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      descriptionController.dispose();
    }
  }

  // ============================================================
  // JOIN WORKSPACE
  // ============================================================

  Future<void> _showJoinDialog() async {
    final codeController = TextEditingController();
    bool loading = false;

    try {
      await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        useSafeArea: true,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (context, setSheetState) {
              final dark =
                  Theme.of(context).brightness == Brightness.dark;

              return Container(
                padding: EdgeInsets.fromLTRB(
                  22,
                  12,
                  22,
                  25 + MediaQuery.of(context).viewInsets.bottom,
                ),
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xFF172033)
                      : Colors.white,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: muted.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),

                    Row(
                      children: [
                        _IconBox(
                          icon: Icons.group_add_rounded,
                          color: const Color(0xFF16A34A),
                        ),
                        const SizedBox(width: 13),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Join Workspace',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Enter your invitation code.',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: loading
                              ? null
                              : () => Navigator.pop(sheetContext),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),

                    const SizedBox(height: 27),

                    const _FormLabel(
                      title: 'Invitation code',
                      subtitle: 'Ask the workspace owner for a code.',
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: codeController,
                      textCapitalization: TextCapitalization.characters,
                      maxLength: 8,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 5,
                      ),
                      decoration: InputDecoration(
                        hintText: 'DF8K2M9P',
                        hintStyle: TextStyle(
                          color: muted.withValues(alpha: 0.45),
                          letterSpacing: 4,
                          fontSize: 18,
                        ),
                        counterText: '',
                        filled: true,
                        fillColor: dark
                            ? const Color(0xFF0F172A)
                            : const Color(0xFFF5F7FB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                      onChanged: (value) {
                        final formatted =
                            value.toUpperCase().replaceAll(' ', '');

                        if (formatted != value) {
                          codeController.value = TextEditingValue(
                            text: formatted,
                            selection: TextSelection.collapsed(
                              offset: formatted.length,
                            ),
                          );
                        }
                      },
                    ),

                    const SizedBox(height: 24),

                    _PrimaryButton(
                      label: 'Join Workspace',
                      icon: Icons.login_rounded,
                      loading: loading,
                      onPressed: () async {
                        final code = codeController.text.trim();

                        if (code.length != 8) {
                          _message('Masukkan kode 8 karakter.');
                          return;
                        }

                        setSheetState(() => loading = true);

                        try {
                          await _service.joinWorkspaceByCode(code);

                          if (!sheetContext.mounted) return;

                          Navigator.pop(sheetContext);
                          _message(
                            'Berhasil bergabung ke Workspace!',
                          );
                        } catch (e) {
                          if (!sheetContext.mounted) return;

                          setSheetState(() => loading = false);
                          _message(
                            e.toString().replaceFirst(
                                  'Exception: ',
                                  '',
                                ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } finally {
      codeController.dispose();
    }
  }

  // ============================================================
  // OPEN DETAIL
  // ============================================================

  Future<void> _openWorkspace(
    String workspaceId,
    Map<String, dynamic> data,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkspaceDetailPage(
          workspaceId: workspaceId,
          workspaceData: data,
          service: _service,
        ),
      ),
    );
  }

  // ============================================================
  // MAIN PAGE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Workspace',
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.6,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Join Workspace',
            onPressed: _showJoinDialog,
            icon: const Icon(Icons.group_add_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _service.getWorkspaces(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat Workspace:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final workspaces = snapshot.data?.docs ?? [];

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
            children: [
              // HERO
              Container(
                padding: const EdgeInsets.all(23),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF2563EB),
                      Color(0xFF1D4ED8),
                      Color(0xFF1E40AF),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(25),
                  boxShadow: [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.22),
                      blurRadius: 22,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -25,
                      top: -35,
                      child: Container(
                        width: 150,
                        height: 150,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.07),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 25,
                      bottom: -60,
                      child: Container(
                        width: 120,
                        height: 120,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(
                            Icons.groups_rounded,
                            color: Colors.white,
                            size: 27,
                          ),
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Work better\ntogether.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 28,
                            height: 1.12,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Create a shared space, organize projects, and collaborate with your team.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 23),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: Colors.white,
                                foregroundColor: primary,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: _showCreateDialog,
                              icon: const Icon(
                                Icons.add_rounded,
                                size: 19,
                              ),
                              label: const Text(
                                'Create Workspace',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.6),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 13,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: _showJoinDialog,
                              icon: const Icon(
                                Icons.login_rounded,
                                size: 18,
                              ),
                              label: const Text(
                                'Join',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              // SECTION HEADER
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'My Workspaces',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.09),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${workspaces.length} workspaces',
                      style: const TextStyle(
                        color: primary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 15),

              if (workspaces.isEmpty)
                _WorkspaceEmpty(
                  onCreate: _showCreateDialog,
                  surface: surface,
                  border: border,
                )
              else
                ...workspaces.map((doc) {
                  final data = doc.data();

                  final isOwner = data['ownerId'] ==
                      FirebaseAuth.instance.currentUser?.uid;

                  final memberIds = List<String>.from(
                    data['memberIds'] ?? [],
                  );

                  final name =
                      (data['name'] ?? 'Untitled Workspace').toString();

                  return _WorkspaceCard(
                    name: name,
                    members: memberIds.length,
                    isOwner: isOwner,
                    surface: surface,
                    border: border,
                    muted: muted,
                    onTap: () => _openWorkspace(doc.id, data),
                  );
                }),
            ],
          );
        },
      ),
    );
  }
}

// ============================================================
// WORKSPACE DETAIL PAGE
// ============================================================

class WorkspaceDetailPage extends StatelessWidget {
  final String workspaceId;
  final Map<String, dynamic> workspaceData;
  final WorkspaceService service;

  const WorkspaceDetailPage({
    super.key,
    required this.workspaceId,
    required this.workspaceData,
    required this.service,
  });

  static const Color primary = Color(0xFF2563EB);

  Future<void> _copyCode(BuildContext context) async {
    try {
      final code = await service.getInviteCode(workspaceId);

      if (code == null || code.isEmpty) {
        throw Exception('Kode undangan tidak tersedia.');
      }

      await Clipboard.setData(ClipboardData(text: code));

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kode undangan berhasil disalin.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _openWorkspaceChat(
    BuildContext context,
    String workspaceName,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => WorkspaceChatPage(
          workspaceId: workspaceId,
          workspaceName: workspaceName,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final currentUid = FirebaseAuth.instance.currentUser?.uid;

    final isOwner = workspaceData['ownerId'] == currentUid;

    final memberIds = List<String>.from(
      workspaceData['memberIds'] ?? [],
    );

    final workspaceName =
        (workspaceData['name'] ?? 'Workspace').toString();

    final isDark =
        Theme.of(context).brightness == Brightness.dark;

    final surface = isDark
        ? const Color(0xFF1E293B)
        : Colors.white;

    final border = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : const Color(0xFFE8EDF4);

    final muted =
        isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Workspace Details',
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 35),
        children: [
          // WORKSPACE HEADER
          Container(
            padding: const EdgeInsets.all(23),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2563EB),
                  Color(0xFF1D4ED8),
                ],
              ),
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: primary.withValues(alpha: 0.18),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  workspaceName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.6,
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  (workspaceData['description'] ?? '')
                          .toString()
                          .isEmpty
                      ? 'No description provided.'
                      : workspaceData['description'].toString(),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    _DetailInfo(
                      icon: Icons.people_outline_rounded,
                      label: '${memberIds.length} members',
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isOwner ? 'OWNER' : 'MEMBER',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 27),

          const _DetailSectionTitle(
            title: 'Workspace tools',
            subtitle: 'Everything your team needs in one place.',
          ),

          const SizedBox(height: 14),

          _FeatureCard(
            icon: Icons.task_alt_rounded,
            color: const Color(0xFF4F46E5),
            title: 'Shared Tasks',
            subtitle: 'Manage tasks with your workspace members.',
            surface: surface,
            border: border,
            muted: muted,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SharedTasksPage(
                    workspaceId: workspaceId,
                    workspaceName: workspaceName,
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 11),

          _FeatureCard(
            icon: Icons.chat_bubble_outline_rounded,
            color: const Color(0xFF16A34A),
            title: 'Workspace Chat',
            subtitle: 'Discuss and share messages with your team.',
            surface: surface,
            border: border,
            muted: muted,
            onTap: () {
              _openWorkspaceChat(context, workspaceName);
            },
          ),

          // INVITATION CODE
          if (isOwner) ...[
            const SizedBox(height: 28),

            const _DetailSectionTitle(
              title: 'Invite members',
              subtitle: 'Share your invitation code with others.',
            ),

            const SizedBox(height: 14),

            FutureBuilder<String?>(
              future: service.getInviteCode(workspaceId),
              builder: (context, snapshot) {
                return Container(
                  padding: const EdgeInsets.all(19),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.09),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: const Icon(
                              Icons.key_rounded,
                              color: primary,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'Invitation code',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (snapshot.connectionState ==
                              ConnectionState.waiting)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      if (snapshot.hasError)
                        Text(
                          'Gagal memuat kode undangan.',
                          style: TextStyle(color: muted),
                        )
                      else if (snapshot.hasData &&
                          snapshot.data != null)
                        Row(
                          children: [
                            Expanded(
                              child: SelectableText(
                                snapshot.data!,
                                style: const TextStyle(
                                  fontSize: 24,
                                  letterSpacing: 4,
                                  fontWeight: FontWeight.w900,
                                  color: primary,
                                ),
                              ),
                            ),
                            IconButton.filled(
                              tooltip: 'Copy code',
                              onPressed: () => _copyCode(context),
                              icon: const Icon(Icons.copy_rounded),
                              style: IconButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        )
                      else if (snapshot.connectionState !=
                          ConnectionState.waiting)
                        Text(
                          'Kode undangan tidak tersedia.',
                          style: TextStyle(color: muted),
                        ),
                      const SizedBox(height: 9),
                      Text(
                        'Anyone with this code can request to join this workspace.',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],

          const SizedBox(height: 28),

          const _DetailSectionTitle(
            title: 'Workspace members',
            subtitle: 'People collaborating in this workspace.',
          ),

          const SizedBox(height: 14),

          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: service.getMembers(workspaceId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Gagal memuat anggota: ${snapshot.error}',
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(25),
                    child: CircularProgressIndicator(),
                  ),
                );
              }

              final members = snapshot.data!.docs;

              if (members.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border),
                  ),
                  child: Text(
                    'Belum ada anggota.',
                    style: TextStyle(color: muted),
                  ),
                );
              }

              return Container(
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: members.asMap().entries.map((entry) {
                    final index = entry.key;
                    final doc = entry.value;
                    final member = doc.data();

                    final name =
                        (member['name'] ?? 'User').toString();

                    final email =
                        (member['email'] ?? '').toString();

                    final role =
                        (member['role'] ?? 'member').toString();

                    return Column(
                      children: [
                        ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 7,
                          ),
                          leading: CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                primary.withValues(alpha: 0.10),
                            child: Text(
                              name.isNotEmpty
                                  ? name[0].toUpperCase()
                                  : 'U',
                              style: const TextStyle(
                                color: primary,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          title: Text(
                            name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              email,
                              style: TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              role.toUpperCase(),
                              style: const TextStyle(
                                color: primary,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                        if (index != members.length - 1)
                          Divider(
                            height: 1,
                            indent: 70,
                            endIndent: 16,
                            color: border,
                          ),
                      ],
                    );
                  }).toList(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// ============================================================
// WORKSPACE CARD
// ============================================================

class _WorkspaceCard extends StatelessWidget {
  const _WorkspaceCard({
    required this.name,
    required this.members,
    required this.isOwner,
    required this.surface,
    required this.border,
    required this.muted,
    required this.onTap,
  });

  final String name;
  final int members;
  final bool isOwner;
  final Color surface;
  final Color border;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 51,
                  height: 51,
                  decoration: BoxDecoration(
                    color: const Color(0xFF2563EB)
                        .withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    color: Color(0xFF2563EB),
                    size: 25,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Row(
                        children: [
                          Icon(
                            Icons.people_outline_rounded,
                            size: 13,
                            color: muted,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '$members members',
                            style: TextStyle(
                              fontSize: 11,
                              color: muted,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              color: muted,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Text(
                            isOwner ? 'Owner' : 'Member',
                            style: TextStyle(
                              fontSize: 11,
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EMPTY WORKSPACE
// ============================================================

class _WorkspaceEmpty extends StatelessWidget {
  const _WorkspaceEmpty({
    required this.onCreate,
    required this.surface,
    required this.border,
  });

  final VoidCallback onCreate;
  final Color surface;
  final Color border;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(26),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: const Color(0xFF2563EB)
                  .withValues(alpha: 0.09),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.folder_shared_outlined,
              size: 34,
              color: Color(0xFF2563EB),
            ),
          ),
          const SizedBox(height: 17),
          const Text(
            'No workspace yet',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Create a workspace or join an existing team to start collaborating.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF64748B),
              fontSize: 12,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 19),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Create Workspace'),
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 13,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// DETAIL FEATURE CARD
// ============================================================

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.surface,
    required this.border,
    required this.muted,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final Color surface;
  final Color border;
  final Color muted;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: border),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(19),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: muted,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 15,
                  color: muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DETAIL SECTION TITLE
// ============================================================

class _DetailSectionTitle extends StatelessWidget {
  const _DetailSectionTitle({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

// ============================================================
// SMALL COMPONENTS
// ============================================================

class _IconBox extends StatelessWidget {
  const _IconBox({
    required this.icon,
    required this.color,
  });

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 49,
      height: 49,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Icon(
        icon,
        color: color,
        size: 24,
      ),
    );
  }
}

class _FormLabel extends StatelessWidget {
  const _FormLabel({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}

class _ModernTextField extends StatelessWidget {
  const _ModernTextField({
    required this.controller,
    required this.hint,
    required this.icon,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String hint;
  final IconData icon;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    final dark =
        Theme.of(context).brightness == Brightness.dark;

    final border = dark
        ? Colors.white.withValues(alpha: 0.07)
        : const Color(0xFFE8EDF4);

    return TextField(
      controller: controller,
      maxLines: maxLines,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          color: Color(0xFF94A3B8),
          fontSize: 12,
        ),
        prefixIcon: Icon(
          icon,
          color: const Color(0xFF64748B),
          size: 19,
        ),
        filled: true,
        fillColor: dark
            ? const Color(0xFF0F172A)
            : const Color(0xFFF5F7FB),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(
            color: Color(0xFF2563EB),
            width: 1.4,
          ),
        ),
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  const _PrimaryButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Color(0xFF3B82F6),
              Color(0xFF2563EB),
            ],
          ),
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF2563EB)
                  .withValues(alpha: 0.20),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton.icon(
          onPressed: loading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Colors.white,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          icon: loading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                )
              : Icon(icon, size: 19),
          label: Text(
            loading ? 'Please wait...' : label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailInfo extends StatelessWidget {
  const _DetailInfo({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: Colors.white,
          size: 17,
        ),
        const SizedBox(width: 7),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

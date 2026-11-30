
import 'dart:async';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../../services/pdf_downloader.dart' as pdf_downloader;
import '../data/chat_service.dart';
import '../data/public_profile_service.dart';
import 'image_preview_page.dart';
import 'pdf_preview_page.dart';

// ======================================================
// DAYFLOW CHAT THEME HELPERS
// ======================================================

const Color _chatBlue = Color(0xFF2563EB);
// All chat accents use the same DayFlow blue palette.
const Color _chatGreen = _chatBlue;
const Color _chatPurple = _chatBlue;

Color _surface(BuildContext context) {
  return Theme.of(context).colorScheme.surface;
}

Color _background(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark ? const Color(0xFF0B141A) : const Color(0xFFEFEAE2);
}

Color _border(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return dark ? const Color(0xFF26343D) : const Color(0xFFE7E3DC);
}

Color _muted(BuildContext context) {
  return Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.55);
}

// ======================================================
// PROFILE CACHE
// ======================================================

final Map<String, Future<Map<String, dynamic>?>> _profileCache = {};

Future<Map<String, dynamic>?> _loadPublicProfile(String uid) {
  return _profileCache.putIfAbsent(uid, () async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('publicProfiles')
          .doc(uid)
          .get();

      if (!snapshot.exists) return null;

      final data = snapshot.data() ?? {};
      String? avatarUrl;

      final path = data['avatarPath']?.toString() ?? '';

      if (path.isNotEmpty) {
        avatarUrl = await PublicProfileService.getAvatarUrl(path);
      }

      return {
        'name': data['name'] ?? 'User',
        'username': data['username'] ?? '',
        'avatarUrl': avatarUrl ?? data['photoUrl'] ?? '',
      };
    } catch (e) {
      debugPrint('PROFILE ERROR: $e');
      return null;
    }
  });
}

// ======================================================
// PROFILE AVATAR
// ======================================================

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({
    super.key,
    required this.uid,
    this.radius = 24,
    this.isGroup = false,
  });

  final String uid;
  final double radius;
  final bool isGroup;

  @override
  Widget build(BuildContext context) {
    if (isGroup) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: _chatPurple.withValues(alpha: 0.12),
        child: Icon(
          Icons.groups_rounded,
          size: radius,
          color: _chatPurple,
        ),
      );
    }

    return FutureBuilder<Map<String, dynamic>?>(
      future: _loadPublicProfile(uid),
      builder: (context, snapshot) {
        final profile = snapshot.data;
        final photo = profile?['avatarUrl']?.toString() ?? '';
        final name = profile?['name']?.toString() ?? 'User';

        if (photo.isNotEmpty) {
          return ClipOval(
            child: Image.network(
              photo,
              width: radius * 2,
              height: radius * 2,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return _fallbackAvatar(name);
              },
            ),
          );
        }

        return _fallbackAvatar(name);
      },
    );
  }

  Widget _fallbackAvatar(String name) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: _chatBlue.withValues(alpha: 0.12),
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'U',
        style: TextStyle(
          color: _chatBlue,
          fontWeight: FontWeight.w800,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}

// ======================================================
// CHAT PAGE
// ======================================================

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final ChatService _service = ChatService();
  final TextEditingController _searchController = TextEditingController();

  String _search = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  String? _otherUserId(Map<String, dynamic> data) {
    final members = List<String>.from(data['memberIds'] ?? []);

    for (final member in members) {
      if (member != _service.uid) return member;
    }

    return null;
  }

  void _showError(Object error) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(error.toString())),
    );
  }

  String _conversationName(Map<String, dynamic> data) {
    if (data['type'] == 'group') {
      return (data['title'] ?? 'Grup').toString();
    }

    final names = Map<String, dynamic>.from(data['memberNames'] ?? {});
    names.remove(_service.uid);

    return names.isNotEmpty
        ? names.values.first.toString()
        : 'Chat pribadi';
  }

  // ======================================================
  // CREATE DIRECT CHAT
  // ======================================================

  Future<void> _createDirectChat() async {
    final controller = TextEditingController();

    final identifier = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final dark = Theme.of(dialogContext).brightness == Brightness.dark;
        final dialogSurface = dark ? const Color(0xFF17232A) : Colors.white;
        final dialogText = dark ? const Color(0xFFEAF0F2) : const Color(0xFF202B32);
        final dialogMuted = dark ? const Color(0xFF9AA9B1) : const Color(0xFF718087);
        final fieldFill = dark ? const Color(0xFF202F37) : const Color(0xFFF5F7F7);
        final fieldBorder = dark ? const Color(0xFF34454E) : const Color(0xFFE5EAEA);

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 410),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              decoration: BoxDecoration(
                color: dialogSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: dark ? const Color(0xFF2B3B43) : const Color(0xFFE9EEEE),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.28 : 0.10),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: _chatGreen.withValues(alpha: 0.13),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.person_add_alt_1_rounded,
                          color: _chatBlue,
                          size: 21,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        tooltip: 'Tutup',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: Icon(Icons.close_rounded, color: dialogMuted, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 13),
                  Text(
                    'Chat pribadi baru',
                    style: TextStyle(
                      color: dialogText,
                      fontSize: 21,
                      height: 1.2,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.45,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mulai percakapan dengan pengguna DayFlow.',
                    style: TextStyle(color: dialogMuted, fontSize: 13, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'IDENTITAS PENGGUNA',
                    style: TextStyle(
                      color: dialogMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 9),
                  TextField(
                    controller: controller,
                    autofocus: true,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        Navigator.pop(dialogContext, value.trim());
                      }
                    },
                    style: TextStyle(color: dialogText, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Email, @username, atau nomor HP',
                      hintStyle: TextStyle(color: dialogMuted.withValues(alpha: 0.85), fontSize: 13),
                      prefixIcon: Icon(Icons.person_outline_rounded, color: dialogMuted, size: 20),
                      filled: true,
                      fillColor: fieldFill,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: fieldBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: fieldBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: _chatBlue, width: 1.4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Spacer(),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: dialogMuted,
                          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                        ),
                        onPressed: () => Navigator.pop(dialogContext),
                        child: const Text('Batal'),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: _chatBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                        ),
                        onPressed: () => Navigator.pop(dialogContext, controller.text.trim()),
                        icon: const Icon(Icons.search_rounded, size: 17),
                        label: const Text('Cari pengguna', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    controller.dispose();

    if (identifier == null || identifier.isEmpty || !mounted) return;

    try {
      final chatId = await _service.createDirectChat(identifier);

      final snapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .get();

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: chatId,
            chatData: snapshot.data() ?? {'type': 'direct'},
          ),
        ),
      );
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  // ======================================================
  // CREATE GROUP CHAT
  // ======================================================

  Future<void> _createGroupChat() async {
    final nameController = TextEditingController();
    final membersController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (dialogContext) {
        final dark = Theme.of(dialogContext).brightness == Brightness.dark;
        final dialogSurface = dark ? const Color(0xFF172033) : Colors.white;
        final dialogText = dark ? const Color(0xFFEAF0FF) : const Color(0xFF202B3C);
        final dialogMuted = dark ? const Color(0xFF9AA8BD) : const Color(0xFF748197);
        final fieldFill = dark ? const Color(0xFF202D43) : const Color(0xFFF5F7FC);
        final fieldBorder = dark ? const Color(0xFF34445F) : const Color(0xFFE2E8F3);

        InputDecoration groupFieldDecoration({
          required String hint,
          required IconData icon,
          String? label,
          bool alignLabel = false,
        }) {
          return InputDecoration(
            labelText: label,
            hintText: hint,
            hintStyle: TextStyle(color: dialogMuted, fontSize: 13),
            labelStyle: TextStyle(color: dialogMuted),
            prefixIcon: Icon(icon, color: dialogMuted, size: 20),
            alignLabelWithHint: alignLabel,
            filled: true,
            fillColor: fieldFill,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: fieldBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: fieldBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _chatBlue, width: 1.4),
            ),
          );
        }

        return Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Container(
              padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
              decoration: BoxDecoration(
                color: dialogSurface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: dark ? const Color(0xFF2B3B55) : const Color(0xFFE8EDF5),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.30 : 0.10),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: _chatBlue.withValues(alpha: 0.11),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.groups_2_outlined,
                            color: _chatBlue,
                            size: 22,
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Tutup',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(dialogContext),
                          icon: Icon(Icons.close_rounded, color: dialogMuted, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Buat grup baru',
                      style: TextStyle(
                        color: dialogText,
                        fontSize: 21,
                        height: 1.2,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.45,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Buat ruang percakapan untuk tim atau temanmu.',
                      style: TextStyle(color: dialogMuted, fontSize: 13, height: 1.4),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      'NAMA GRUP',
                      style: TextStyle(
                        color: dialogMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.sentences,
                      textInputAction: TextInputAction.next,
                      style: TextStyle(color: dialogText, fontSize: 14),
                      decoration: groupFieldDecoration(
                        hint: 'Contoh: Tim Desain DayFlow',
                        icon: Icons.drive_file_rename_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'ANGGOTA GRUP',
                      style: TextStyle(
                        color: dialogMuted,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 9),
                    TextField(
                      controller: membersController,
                      minLines: 2,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.none,
                      style: TextStyle(color: dialogText, fontSize: 14),
                      decoration: groupFieldDecoration(
                        hint: 'Email, username, atau nomor HP dipisahkan koma',
                        icon: Icons.person_add_alt_1_rounded,
                        alignLabel: true,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(Icons.info_outline_rounded, size: 15, color: dialogMuted),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Pisahkan setiap identitas anggota dengan tanda koma.',
                            style: TextStyle(color: dialogMuted, fontSize: 11, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 23),
                    Row(
                      children: [
                        const Spacer(),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: dialogMuted,
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                          ),
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Batal'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: _chatBlue,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(11),
                            ),
                          ),
                          onPressed: () => Navigator.pop(dialogContext, {
                            'name': nameController.text.trim(),
                            'members': membersController.text.trim(),
                          }),
                          icon: const Icon(Icons.group_add_outlined, size: 17),
                          label: const Text(
                            'Buat grup',
                            style: TextStyle(fontWeight: FontWeight.w600),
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
      },
    );

    nameController.dispose();
    membersController.dispose();

    if (result == null || !mounted) return;

    final members = (result['members'] ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    try {
      final chatId = await _service.createGroupChat(
        name: result['name'] ?? '',
        emails: members,
      );

      final snapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .get();

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: chatId,
            chatData: snapshot.data() ?? {
              'type': 'group',
              'title': result['name'],
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) _showError(e);
    }
  }

  // ======================================================
  // EMPTY STATE
  // ======================================================

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: BoxDecoration(
                color: _chatBlue.withValues(alpha: 0.10),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.forum_outlined,
                size: 38,
                color: _chatBlue,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Belum ada percakapan',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Mulai percakapan dengan teman atau buat grup baru.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: _muted(context),
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _createDirectChat,
              icon: const Icon(Icons.add),
              label: const Text('Mulai chat'),
              style: FilledButton.styleFrom(
                backgroundColor: _chatBlue,
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 13,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // CONVERSATION ITEM
  // ======================================================

  Widget _conversationItem(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    final isGroup = data['type'] == 'group';
    final otherUid = isGroup ? null : _otherUserId(data);
    final name = _conversationName(data);
    final lastMessage = (data['lastMessage'] ?? 'Belum ada pesan').toString();

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatRoomPage(chatId: doc.id, chatData: data),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            isGroup
                ? const ProfileAvatar(uid: '', radius: 27, isGroup: true)
                : ProfileAvatar(uid: otherUid ?? '', radius: 27),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 13, color: _muted(context)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }



  // ======================================================
  // CHAT PAGE BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: _surface(context),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: _border(context)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) {
                      setState(() => _search = value.toLowerCase().trim());
                    },
                    decoration: InputDecoration(
                      hintText: 'Cari percakapan...',
                      hintStyle: TextStyle(
                        color: _muted(context),
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: _muted(context),
                        size: 21,
                      ),
                      suffixIcon: _search.isNotEmpty
                          ? IconButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _search = '');
                              },
                              icon: const Icon(Icons.close, size: 18),
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              PopupMenuButton<String>(
                tooltip: 'Buat percakapan',
                offset: const Offset(0, 45),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                onSelected: (value) {
                  if (value == 'direct') {
                    _createDirectChat();
                  } else {
                    _createGroupChat();
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'direct',
                    child: Row(
                      children: [
                        Icon(Icons.person_add_alt_1_outlined, size: 20),
                        SizedBox(width: 10),
                        Text('Chat pribadi'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'group',
                    child: Row(
                      children: [
                        Icon(Icons.groups_outlined, size: 20),
                        SizedBox(width: 10),
                        Text('Buat grup'),
                      ],
                    ),
                  ),
                ],
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: const BoxDecoration(
                    color: _chatBlue,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.add_rounded,
                    color: Colors.white,
                    size: 25,
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _service.getConversations(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Gagal memuat percakapan:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: _chatBlue,
                  ),
                );
              }

              final conversations = snapshot.data!.docs.where((doc) {
                final data = doc.data();
                final name = _conversationName(data).toLowerCase();
                final message =
                    (data['lastMessage'] ?? '').toString().toLowerCase();

                return name.contains(_search) ||
                    message.contains(_search);
              }).toList();

              if (conversations.isEmpty) {
                return _emptyState();
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(0, 0, 0, 20),
                itemCount: conversations.length,
                separatorBuilder: (_, __) => Padding(
                  padding: const EdgeInsets.only(left: 68),
                  child: Divider(
                    height: 1,
                    color: _border(context),
                  ),
                ),
                itemBuilder: (context, index) {
                  return _conversationItem(conversations[index]);
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

// ======================================================
// CHAT ROOM
// ======================================================

class ChatRoomPage extends StatefulWidget {
  const ChatRoomPage({
    super.key,
    required this.chatId,
    required this.chatData,
  });

  final String chatId;
  final Map<String, dynamic> chatData;

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final ChatService _service = ChatService();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _imagePicker = ImagePicker();

  bool _sending = false;
  Map<String, dynamic>? _replyTo;
  Timer? _typingTimer;

  final Map<String, Future<String>> _attachmentUrlCache = {};

  bool get _isGroup => widget.chatData['type'] == 'group';

  String? get _otherUid {
    final members = List<String>.from(widget.chatData['memberIds'] ?? []);

    for (final id in members) {
      if (id != _service.uid) return id;
    }

    return null;
  }

  String get _title {
    if (_isGroup) {
      return (widget.chatData['title'] ?? 'Grup').toString();
    }

    final names =
        Map<String, dynamic>.from(widget.chatData['memberNames'] ?? {});

    names.remove(_service.uid);

    return names.isNotEmpty
        ? names.values.first.toString()
        : 'Chat pribadi';
  }

  Future<String> _getCachedAttachmentUrl(String path) {
    return _attachmentUrlCache.putIfAbsent(
      path,
      () => _service.getAttachmentUrl(path),
    );
  }

  void _retryAttachment(String path) {
    setState(() {
      _attachmentUrlCache.remove(path);
    });
  }

  @override
  void initState() {
    super.initState();
    _markExistingMessagesRead();
  }

  // ======================================================
  // READ RECEIPT
  // ======================================================

  Future<void> _markExistingMessagesRead() async {
    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('chats')
          .doc(widget.chatId)
          .collection('messages')
          .get();

      await _service.markMessagesRead(widget.chatId, snapshot.docs);
    } catch (e) {
      debugPrint('MARK READ ERROR: $e');
    }
  }

  // ======================================================
  // TYPING
  // ======================================================

  void _onTextChanged(String value) {
    _service.setTyping(widget.chatId, value.trim().isNotEmpty);

    _typingTimer?.cancel();

    _typingTimer = Timer(const Duration(seconds: 3), () {
      _service.setTyping(widget.chatId, false);
    });
  }

  // ======================================================
  // SEND MESSAGE
  // ======================================================

  Future<void> _send() async {
    final text = _controller.text.trim();

    if (text.isEmpty || _sending) return;

    setState(() => _sending = true);

    _controller.clear();
    _typingTimer?.cancel();

    final reply = _replyTo;
    setState(() => _replyTo = null);

    try {
      await _service.sendMessage(
        chatId: widget.chatId,
        text: text,
        replyTo: reply,
      );

      await _service.setTyping(widget.chatId, false);
    } catch (e) {
      if (mounted) {
        _controller.text = text;
        setState(() => _replyTo = reply);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengirim pesan: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ======================================================
  // PICK IMAGE
  // ======================================================

  Future<void> _pickImage() async {
    try {
      final file = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      await _upload(
        bytes: bytes,
        name: file.name,
        mime: _service.detectMimeType(file.name),
        image: true,
      );
    } catch (e) {
      _error('Gagal memilih gambar: $e');
    }
  }

  // ======================================================
  // PICK FILE
  // ======================================================

  Future<void> _pickFile() async {
    try {
      const typeGroup = XTypeGroup(label: 'Semua file');

      final file = await openFile(
        acceptedTypeGroups: [typeGroup],
      );

      if (file == null) return;

      final bytes = await file.readAsBytes();

      await _upload(
        bytes: bytes,
        name: file.name,
        mime: _service.detectMimeType(file.name),
        image: false,
      );
    } catch (e) {
      _error('Gagal memilih file: $e');
    }
  }

  // ======================================================
  // UPLOAD
  // ======================================================

  Future<void> _upload({
    required List<int> bytes,
    required String name,
    required String mime,
    required bool image,
  }) async {
    if (_sending) return;

    setState(() => _sending = true);

    try {
      await _service.sendAttachment(
        chatId: widget.chatId,
        bytes: Uint8List.fromList(bytes),
        fileName: name,
        mimeType: mime,
        isImage: image,
      );
    } catch (e) {
      _error('Gagal mengunggah file: $e');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  void _error(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ======================================================
  // PDF DOWNLOAD
  // ======================================================

  Future<void> _downloadPdf(String url, String name) async {
    try {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sedang mengunduh PDF...')),
      );

      final fileName = name.toLowerCase().endsWith('.pdf')
          ? name
          : '$name.pdf';

      final result = await pdf_downloader.downloadPdf(
        url,
        fileName,
      );

      if (!mounted) return;

      if (result != null && result.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF berhasil diunduh: $fileName'),
            duration: const Duration(seconds: 4),
          ),
        );
      } else {
        _error('PDF gagal diunduh.');
      }
    } catch (e) {
      _error('Gagal download PDF: $e');
    }
  }

  // ======================================================
  // REPLY
  // ======================================================

  void _reply(Map<String, dynamic> data, String messageId) {
    setState(() {
      _replyTo = {
        'messageId': messageId,
        'senderName': data['senderName'] ?? 'User',
        'text': data['text'] ?? '',
        'type': data['type'] ?? 'text',
      };
    });
  }

  Future<void> _messageMenu(
    QueryDocumentSnapshot<Map<String, dynamic>> message,
    bool isMe,
  ) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: _surface(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(22),
        ),
      ),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: _muted(context).withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.reply_rounded),
                title: const Text('Balas pesan'),
                onTap: () => Navigator.pop(context, 'reply'),
              ),
              if (isMe)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: Colors.red,
                  ),
                  title: const Text(
                    'Hapus pesan',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () => Navigator.pop(context, 'delete'),
                ),
            ],
          ),
        ),
      ),
    );

    if (!mounted) return;

    if (action == 'reply') {
      _reply(message.data(), message.id);
    } else if (action == 'delete') {
      try {
        final path = message.data()['filePath']?.toString();

        await _service.deleteMessage(
          chatId: widget.chatId,
          messageId: message.id,
        );

        if (path != null) {
          _attachmentUrlCache.remove(path);
        }
      } catch (e) {
        _error('Gagal menghapus pesan: $e');
      }
    }
  }

  // ======================================================
  // ATTACHMENT ERROR
  // ======================================================

  Widget _attachmentError({
    required String message,
    required VoidCallback onRetry,
  }) {
    return Container(
      width: 230,
      constraints: const BoxConstraints(minHeight: 120),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _background(context),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            size: 34,
            color: Colors.redAccent,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh, size: 16),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // ATTACHMENT
  // ======================================================

  Widget _attachment(Map<String, dynamic> data) {
    final type = data['type']?.toString() ?? 'text';
    final path = data['filePath']?.toString() ?? '';
    final name = data['fileName']?.toString() ?? 'Lampiran';

    if (path.isEmpty) {
      return const Text('Lampiran tidak tersedia: path kosong.');
    }

    return FutureBuilder<String>(
      future: _getCachedAttachmentUrl(path),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            width: 230,
            height: 180,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _background(context),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const CircularProgressIndicator(
              color: _chatBlue,
            ),
          );
        }

        if (snapshot.hasError ||
            !snapshot.hasData ||
            snapshot.data!.isEmpty) {
          return _attachmentError(
            message: 'Gagal mengambil URL lampiran.',
            onRetry: () => _retryAttachment(path),
          );
        }

        final attachmentUrl = snapshot.data!;

        // IMAGE
        if (type == 'image') {
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ImagePreviewPage(
                    imageUrl: attachmentUrl,
                    fileName: name,
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.network(
                attachmentUrl,
                width: 230,
                height: 190,
                fit: BoxFit.cover,
                loadingBuilder: (context, child, progress) {
                  if (progress == null) return child;

                  return Container(
                    width: 230,
                    height: 190,
                    alignment: Alignment.center,
                    color: _background(context),
                    child: const CircularProgressIndicator(
                      color: _chatBlue,
                    ),
                  );
                },
                errorBuilder: (context, error, stackTrace) {
                  return _attachmentError(
                    message: 'Gambar gagal ditampilkan.',
                    onRetry: () => _retryAttachment(path),
                  );
                },
              ),
            ),
          );
        }

        // FILE / PDF
        final isPdf = name.toLowerCase().endsWith('.pdf');

        return Container(
          width: 260,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _background(context),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: _border(context)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 46,
                decoration: BoxDecoration(
                  color: isPdf
                      ? Colors.red.withValues(alpha: 0.10)
                      : _chatBlue.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  isPdf
                      ? Icons.picture_as_pdf_rounded
                      : Icons.insert_drive_file_outlined,
                  size: 24,
                  color: isPdf ? Colors.red : _chatBlue,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${((data['fileSize'] ?? 0) / 1024).toStringAsFixed(1)} KB',
                      style: TextStyle(
                        fontSize: 10,
                        color: _muted(context),
                      ),
                    ),
                    if (isPdf)
                      const Text(
                        'PDF Document',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.redAccent,
                        ),
                      ),
                  ],
                ),
              ),
              if (isPdf) ...[
                IconButton(
                  tooltip: 'Preview PDF',
                  visualDensity: VisualDensity.compact,
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PdfPreviewPage(
                          pdfUrl: attachmentUrl,
                          fileName: name,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 20,
                  ),
                ),
                IconButton(
                  tooltip: 'Download PDF',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _downloadPdf(attachmentUrl, name),
                  icon: const Icon(
                    Icons.download_outlined,
                    size: 20,
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  // ======================================================
  // REPLY PREVIEW
  // ======================================================

  Widget _replyPreview(Map<String, dynamic> reply) {
    final text = (reply['text'] ?? '').toString();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: _chatBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: const Border(
          left: BorderSide(
            color: _chatBlue,
            width: 3,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (reply['senderName'] ?? 'User').toString(),
            style: const TextStyle(
              color: _chatBlue,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            text.isEmpty ? 'Lampiran' : text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: _muted(context),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // MESSAGE BUBBLE
  // ======================================================

  Widget _messageBubble(
    QueryDocumentSnapshot<Map<String, dynamic>> message,
  ) {
    final data = message.data();
    final isMe = data['senderId'] == _service.uid;
    final readBy = List<String>.from(data['readBy'] ?? []);
    final members = List<String>.from(widget.chatData['memberIds'] ?? []);
    final otherMembers = members.where((id) => id != _service.uid).toList();
    final allRead = otherMembers.isNotEmpty && otherMembers.every(readBy.contains);
    final reply = data['replyTo'] as Map<String, dynamic>?;
    final dark = Theme.of(context).brightness == Brightness.dark;

    final bubbleColor = isMe
        ? (dark ? const Color(0xFF1E40AF) : const Color(0xFFDBEAFE))
        : (dark ? const Color(0xFF202C33) : Colors.white);
    final textColor = dark ? const Color(0xFFE9EDEF) : const Color(0xFF111B21);

    return GestureDetector(
      onLongPress: () => _messageMenu(message, isMe),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.80),
          margin: const EdgeInsets.only(bottom: 7),
          padding: const EdgeInsets.fromLTRB(11, 9, 9, 6),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(9),
              topRight: const Radius.circular(9),
              bottomLeft: Radius.circular(isMe ? 9 : 3),
              bottomRight: Radius.circular(isMe ? 3 : 9),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: dark ? 0.08 : 0.035),
                blurRadius: 1,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isMe && _isGroup)
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Text(
                    (data['senderName'] ?? 'User').toString(),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: _chatBlue),
                  ),
                ),
              if (reply != null) _replyPreview(reply),
              if (data['type'] == 'image' || data['type'] == 'file')
                _attachment(data)
              else
                Text(
                  data['text']?.toString() ?? '',
                  style: TextStyle(fontSize: 14, height: 1.35, color: textColor),
                ),
              if (isMe)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        allRead ? 'Dibaca' : 'Terkirim',
                        style: TextStyle(fontSize: 9, color: dark ? Colors.white60 : const Color(0xFF667781)),
                      ),
                      const SizedBox(width: 3),
                      Icon(
                        Icons.done_all,
                        size: 15,
                        color: allRead ? const Color(0xFF2563EB) : (dark ? Colors.white54 : const Color(0xFF8696A0)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }



  // ======================================================
  // REPLY INPUT BAR
  // ======================================================

  Widget _replyInputPreview() {
    if (_replyTo == null) return const SizedBox.shrink();

    final text = (_replyTo!['text'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: _chatBlue.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: const Border(
          left: BorderSide(
            color: _chatBlue,
            width: 3,
          ),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.reply_rounded,
            color: _chatBlue,
            size: 19,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Membalas pesan',
                  style: TextStyle(
                    color: _chatBlue,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                  ),
                ),
                Text(
                  '${_replyTo!['senderName']}: ${text.isEmpty ? 'Lampiran' : text}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: _muted(context),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () {
              setState(() => _replyTo = null);
            },
            icon: Icon(
              Icons.close,
              size: 18,
              color: _muted(context),
            ),
          ),
        ],
      ),
    );
  }

  // ======================================================
  // MESSAGE INPUT
  // ======================================================

  Widget _messageInput() {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
        decoration: BoxDecoration(
          color: _surface(context),
          border: Border(
            top: BorderSide(color: _border(context)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            PopupMenuButton<String>(
              tooltip: 'Lampiran',
              offset: const Offset(0, -110),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              onSelected: (value) {
                if (value == 'image') _pickImage();
                if (value == 'file') _pickFile();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'image',
                  child: Row(
                    children: [
                      Icon(Icons.image_outlined, color: _chatBlue),
                      SizedBox(width: 10),
                      Text('Kirim gambar'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'file',
                  child: Row(
                    children: [
                      Icon(Icons.attach_file, color: _chatBlue),
                      SizedBox(width: 10),
                      Text('Kirim file'),
                    ],
                  ),
                ),
              ],
              child: Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: _background(context),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: _border(context)),
                ),
                child: Icon(
                  Icons.add_rounded,
                  color: _muted(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: _background(context),
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: _border(context)),
                ),
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  onChanged: _onTextChanged,
                  textCapitalization: TextCapitalization.sentences,
                  onSubmitted: (_) => _send(),
                  decoration: InputDecoration(
                    hintText: 'Tulis pesan...',
                    hintStyle: TextStyle(
                      color: _muted(context),
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: 45,
              height: 45,
              child: IconButton(
                onPressed: _sending ? null : _send,
                style: IconButton.styleFrom(
                  backgroundColor: _chatGreen,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: _chatGreen.withValues(alpha: 0.5),
                  shape: const CircleBorder(),
                ),
                icon: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.send_rounded,
                        size: 19,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // TYPING INDICATOR
  // ======================================================

  Widget _typingIndicator() {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _service.getTypingUsers(widget.chatId),
      builder: (context, snapshot) {
        final users = snapshot.data?.docs
                .where((doc) => doc.id != _service.uid)
                .toList() ??
            [];

        if (users.isEmpty) {
          return const SizedBox.shrink();
        }

        final names = users
            .map(
              (doc) => doc.data()['name']?.toString() ?? 'User',
            )
            .join(', ');

        return Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 9),
          child: Row(
            children: [
              Container(
                width: 27,
                height: 27,
                decoration: BoxDecoration(
                  color: _chatBlue.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.more_horiz,
                  color: _chatBlue,
                  size: 17,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$names sedang mengetik...',
                style: TextStyle(
                  fontSize: 11,
                  color: _muted(context),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ======================================================
  // EMPTY MESSAGE
  // ======================================================

  Widget _emptyMessages() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: _chatBlue.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                size: 34,
                color: _chatBlue,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Mulai percakapan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Kirim pesan pertama dan mulai ngobrol.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: _muted(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ======================================================
  // DISPOSE
  // ======================================================

  @override
  void dispose() {
    _typingTimer?.cancel();
    _service.setTyping(widget.chatId, false);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // ======================================================
  // CHAT ROOM BUILD
  // ======================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background(context),
      appBar: AppBar(
        backgroundColor: _surface(context),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Row(
          children: [
            if (_isGroup)
              const ProfileAvatar(
                uid: '',
                radius: 20,
                isGroup: true,
              )
            else
              ProfileAvatar(
                uid: _otherUid ?? '',
                radius: 20,
              ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _isGroup ? 'Grup DayFlow' : 'Chat pribadi',
                    style: TextStyle(
                      fontSize: 11,
                      color: _muted(context),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: _service.getMessages(widget.chatId),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      'Gagal memuat pesan:\n${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: _chatBlue,
                    ),
                  );
                }

                final messages = snapshot.data!.docs;

                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    _service.markMessagesRead(
                      widget.chatId,
                      messages,
                    );
                  }
                });

                if (messages.isEmpty) {
                  return _emptyMessages();
                }

                return ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.fromLTRB(15, 18, 15, 12),
                  itemCount: messages.length,
                  itemBuilder: (_, index) {
                    return _messageBubble(messages[index]);
                  },
                );
              },
            ),
          ),
          _typingIndicator(),
          _replyInputPreview(),
          _messageInput(),
        ],
      ),
    );
  }
}

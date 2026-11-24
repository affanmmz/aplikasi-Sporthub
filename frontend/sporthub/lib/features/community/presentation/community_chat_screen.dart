import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_state_provider.dart';

class CommunityChatScreen extends ConsumerStatefulWidget {
  final DataMap community;

  const CommunityChatScreen({super.key, required this.community});

  @override
  ConsumerState<CommunityChatScreen> createState() => _CommunityChatScreenState();
}

class _CommunityChatScreenState extends ConsumerState<CommunityChatScreen> {
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  Timer? _pollingTimer;
  DataMapList _messages = [];
  bool _isLoading = true;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _pollingTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      _pollMessages();
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _msgController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    try {
      final id = widget.community['id']?.toString() ?? '';
      final res = await ApiClient.dio.get('/communities/$id/messages');
      final list = res.data['data'] as List;
      if (!mounted) return;
      setState(() {
        _messages = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
        _isLoading = false;
      });
      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      _showError('Gagal memuat chat: ${_extractError(e)}');
    }
  }

  Future<void> _pollMessages() async {
    if (_isSending || _isLoading) return;
    try {
      final id = widget.community['id']?.toString() ?? '';
      final res = await ApiClient.dio.get('/communities/$id/messages');
      final list = res.data['data'] as List;
      final fetched = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      if (!mounted || _isSending) return;

      final hasNewMessage = fetched.length != _messages.length ||
          (fetched.isNotEmpty &&
              _messages.isNotEmpty &&
              fetched.last['id']?.toString() != _messages.last['id']?.toString());

      if (hasNewMessage) {
        setState(() {
          _messages = fetched;
        });
        _scrollToBottom();
      }
    } catch (_) {
      // Abaikan error sementara saat polling background agar tidak mengganggu chat
    }
  }

  String _extractError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return e.message ?? 'Koneksi ke server gagal';
    }
    return e.toString();
  }

  void _showError(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text), backgroundColor: AppColors.primaryRed),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;

    final user = ref.read(userProfileProvider);
    final id = widget.community['id']?.toString() ?? '';
    final tempId = 'temp-${DateTime.now().millisecondsSinceEpoch}';

    _msgController.clear();

    final optimisticMsg = <String, dynamic>{
      'id': tempId,
      'community_id': id,
      'user_id': user.id,
      'sender_name': user.name,
      'message': text,
    };

    setState(() {
      _messages = [..._messages, optimisticMsg];
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final res = await ApiClient.dio.post('/communities/$id/messages', data: {
        'userId': user.id,
        'senderName': user.name,
        'message': text,
      });
      final saved = Map<String, dynamic>.from(res.data['data'] as Map);
      if (!mounted) return;
      setState(() {
        _messages = _messages.map((m) => m['id'] == tempId ? saved : m).toList();
        _isSending = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages = _messages.where((m) => m['id'] != tempId).toList();
        _isSending = false;
      });
      _showError('Pesan gagal terkirim: ${_extractError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final name = (widget.community['name']?.toString() ?? 'Komunitas').toUpperCase();
    final sport = widget.community['sport']?.toString() ?? 'Olahraga';
    final schedule = widget.community['schedule']?.toString() ?? 'Jadwal fleksibel';
    final members = widget.community['members'] ?? 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.textWhite,
        titleSpacing: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.w800)),
            Text(
              '$sport · $members Anggota · Live',
              style: const TextStyle(color: AppColors.accentOrange, fontSize: 12),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _loadMessages,
            icon: const Icon(Icons.refresh, color: AppColors.textSecondary),
            tooltip: 'Muat ulang pesan',
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.maroonGradient,
            child: Row(
              children: [
                const Icon(Icons.calendar_today, size: 15, color: AppColors.accentOrange),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Jadwal Mabar: $schedule',
                    style: const TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryRed))
                : _messages.isEmpty
                    ? Center(
                        child: Text(
                          'Belum ada obrolan.\nMulai sapa anggota komunitas!',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium,
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final sender = msg['sender_name']?.toString() ?? 'Pemain';
                          final body = msg['message']?.toString() ?? '';
                          final isSystem = sender == 'Sistem';
                          final isMe = (msg['user_id'] != null && msg['user_id'].toString() == user.id) ||
                              sender == user.name;

                          if (isSystem) {
                            return Center(
                              child: Container(
                                margin: const EdgeInsets.symmetric(vertical: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                  color: AppColors.cardSurface,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  body,
                                  style: const TextStyle(color: AppColors.accentOrange, fontSize: 11),
                                ),
                              ),
                            );
                          }

                          return Align(
                            alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                              constraints: BoxConstraints(
                                maxWidth: MediaQuery.of(context).size.width * 0.74,
                              ),
                              decoration: BoxDecoration(
                                color: isMe ? AppColors.primaryRed : AppColors.cardSurface,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                                  bottomRight: Radius.circular(isMe ? 4 : 16),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Text(
                                        sender,
                                        style: const TextStyle(
                                          color: AppColors.accentOrange,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  Text(
                                    body,
                                    style: const TextStyle(color: AppColors.textWhite, fontSize: 14),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: AppColors.cardSurface,
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      style: const TextStyle(color: AppColors.textWhite),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: 'Tulis pesan ke grup...',
                        hintStyle: AppTypography.bodyMedium,
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  CircleAvatar(
                    radius: 23,
                    backgroundColor: AppColors.primaryRed,
                    child: IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(Icons.send_rounded, color: AppColors.textWhite, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
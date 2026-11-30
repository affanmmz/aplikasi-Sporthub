import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/app_state_provider.dart';

class ChallengeChatScreen extends ConsumerStatefulWidget {
  final DataMap challenge;

  const ChallengeChatScreen({super.key, required this.challenge});

  @override
  ConsumerState<ChallengeChatScreen> createState() =>
      _ChallengeChatScreenState();
}

class _ChallengeChatScreenState extends ConsumerState<ChallengeChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  DataMapList _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _accessDeniedMessage;
  Timer? _pollingTimer;

  String get _challengeId => (widget.challenge['id'] ?? '').toString();

  @override
  void initState() {
    super.initState();
    _fetchMessages();
    _pollingTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => _fetchMessages(silent: true),
    );
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _fetchMessages({bool silent = false}) async {
    final user = ref.read(userProfileProvider);
    try {
      final response = await ApiClient.dio.get(
        '/challenges/$_challengeId/messages',
        queryParameters: {'userId': user.id},
      );
      final list = response.data['data'] as List;
      if (!mounted) return;
      final parsed = list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      final hadNew = parsed.length > _messages.length;
      setState(() {
        _messages = parsed;
        _isLoading = false;
        _accessDeniedMessage = null;
      });
      if (hadNew) {
        _scrollToBottom();
      }
    } on DioException catch (e) {
      if (!mounted) return;
      if (e.response?.statusCode == 403) {
        _pollingTimer?.cancel();
        setState(() {
          _isLoading = false;
          _accessDeniedMessage =
              e.response?.data['message']?.toString() ?? 'Akses chat ditolak.';
        });
      } else if (!silent) {
        setState(() => _isLoading = false);
      }
    }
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
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || _accessDeniedMessage != null) return;

    final user = ref.read(userProfileProvider);
    setState(() => _isSending = true);
    _messageController.clear();

    try {
      await ApiClient.dio.post(
        '/challenges/$_challengeId/messages',
        data: {
          'userId': user.id,
          'senderName': user.name.isEmpty ? 'Pemain SportHub' : user.name,
          'message': text,
        },
      );
      await _fetchMessages(silent: true);
    } on DioException catch (e) {
      if (mounted && e.response?.statusCode == 403) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.primaryRed,
            content: Text(
              e.response?.data['message']?.toString() ?? 'Akses chat ditolak.',
            ),
          ),
        );
      }
    }

    if (mounted) {
      setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final title = (widget.challenge['title'] ?? 'Sparring').toString();
    final sport = (widget.challenge['sport'] ?? '').toString();
    final venue = (widget.challenge['venue'] ?? '').toString();
    final schedule = (widget.challenge['schedule'] ?? '').toString();
    final acceptedBy = (widget.challenge['acceptedBy'] ?? '').toString();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.cardSurface,
        foregroundColor: AppColors.textWhite,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.bold),
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              acceptedBy.isNotEmpty
                  ? 'VS $acceptedBy · $sport'
                  : '$sport · $venue',
              style: AppTypography.bodyMedium.copyWith(
                fontSize: 11,
                color: AppColors.accentOrange,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: AppColors.maroonGradient,
            child: Row(
              children: [
                const Icon(Icons.sports_soccer_rounded,
                    color: AppColors.accentOrange, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '$schedule · $venue',
                    style: const TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primaryRed),
                  )
                : _accessDeniedMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.lock_outline_rounded,
                                  color: AppColors.accentOrange, size: 42),
                              const SizedBox(height: 12),
                              Text(
                                _accessDeniedMessage!,
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    : _messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'Belum ada pesan.\nMulai chat untuk koordinasi jam & lokasi main!',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.all(16),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              final msg = _messages[index];
                              final senderName =
                                  (msg['sender_name'] ?? 'Pemain').toString();
                              final senderId = msg['user_id']?.toString();
                              final text = (msg['message'] ?? '').toString();
                              final isSystem = senderName == 'Sistem';
                              final isMe = !isSystem &&
                                  ((user.id != null && senderId == user.id) ||
                                      (user.name.isNotEmpty &&
                                          senderName == user.name));

                              if (isSystem) {
                                return Center(
                                  child: Container(
                                    margin:
                                        const EdgeInsets.symmetric(vertical: 8),
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: AppColors.cardSurface,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      text,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        color: AppColors.accentOrange,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                );
                              }

                              return Align(
                                alignment: isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: Container(
                                  constraints: BoxConstraints(
                                    maxWidth:
                                        MediaQuery.of(context).size.width *
                                            0.75,
                                  ),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: isMe
                                        ? AppColors.primaryRed
                                        : AppColors.cardSurface,
                                    borderRadius: BorderRadius.only(
                                      topLeft: const Radius.circular(16),
                                      topRight: const Radius.circular(16),
                                      bottomLeft: Radius.circular(isMe ? 16 : 4),
                                      bottomRight:
                                          Radius.circular(isMe ? 4 : 16),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: isMe
                                        ? CrossAxisAlignment.end
                                        : CrossAxisAlignment.start,
                                    children: [
                                      if (!isMe) ...[
                                        Text(
                                          senderName,
                                          style: const TextStyle(
                                            color: AppColors.accentOrange,
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 3),
                                      ],
                                      Text(
                                        text,
                                        style: const TextStyle(
                                          color: AppColors.textWhite,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
          ),
          if (_accessDeniedMessage == null)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
              color: AppColors.cardSurface,
              child: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _messageController,
                        style: const TextStyle(color: AppColors.textWhite),
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _sendMessage(),
                        decoration: InputDecoration(
                          hintText: 'Tulis pesan ke lawan...',
                          hintStyle: AppTypography.bodyMedium,
                          filled: true,
                          fillColor: AppColors.background,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.primaryRed,
                      child: IconButton(
                        onPressed: _isSending ? null : _sendMessage,
                        icon: const Icon(Icons.send_rounded,
                            color: Colors.white, size: 20),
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
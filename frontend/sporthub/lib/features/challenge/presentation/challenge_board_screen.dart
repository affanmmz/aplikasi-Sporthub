import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/providers/app_state_provider.dart';
import 'challenge_chat_screen.dart';
import 'create_challenge_screen.dart';

class ChallengeBoardScreen extends ConsumerStatefulWidget {
  const ChallengeBoardScreen({super.key});

  @override
  ConsumerState<ChallengeBoardScreen> createState() =>
      _ChallengeBoardScreenState();
}

class _ChallengeBoardScreenState extends ConsumerState<ChallengeBoardScreen> {
  bool _showOpponentTab = true;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(userProfileProvider);
    final allChallenges = ref.watch(challengeListProvider);
    final filtered = allChallenges
        .where((c) => (c['isOpponent'] as bool) == _showOpponentTab)
        .toList();

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'PAPAN TANTANGAN',
                    style: AppTypography.displayLarge,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryRed,
                    foregroundColor: AppColors.textWhite,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    minimumSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const CreateChallengeScreen()),
                    );
                  },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Posting'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Toggle Cari Lawan vs Cari Rekan
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.cardSurface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showOpponentTab = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: _showOpponentTab
                              ? AppColors.primaryRed
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cari Lawan',
                          style: TextStyle(
                            color: _showOpponentTab
                                ? AppColors.textWhite
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _showOpponentTab = false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: !_showOpponentTab
                              ? AppColors.primaryRed
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          'Cari Rekan',
                          style: TextStyle(
                            color: !_showOpponentTab
                                ? AppColors.textWhite
                                : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            Expanded(
              child: RefreshIndicator(
                color: AppColors.primaryRed,
                onRefresh: () =>
                    ref.read(challengeListProvider.notifier).fetchChallenges(),
                child: filtered.isEmpty
                    ? ListView(
                        children: [
                          const SizedBox(height: 100),
                          Center(
                            child: Text(
                              'Belum ada postingan pada kategori ini',
                              style: AppTypography.bodyMedium,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final item = filtered[index];
                          final isOpponent = item['isOpponent'] as bool;
                          final isMatched = item['status'] == 'matched';
                          final acceptedBy =
                              item['acceptedBy']?.toString() ?? '';
                          final creatorId = item['userId']?.toString();
                          final acceptedById = item['acceptedById']?.toString();
                          final participants =
                              (item['participants'] as List?) ?? [];
                          final maxPlayers = (item['maxPlayers'] as int?) ?? 4;

                          final isMyPost = user.id != null &&
                              creatorId != null &&
                              user.id == creatorId;
                          final isAcceptor = user.id != null &&
                              acceptedById != null &&
                              user.id == acceptedById;
                          final isMabarMember = !isOpponent &&
                              user.id != null &&
                              (isMyPost ||
                                  participants.any((p) =>
                                      (p as Map)['id']?.toString() == user.id));

                          final canChat = isOpponent
                              ? (isMatched && (isMyPost || isAcceptor))
                              : isMabarMember;

                          final canCancel = isMyPost &&
                              (!isOpponent || !isMatched);

                          return Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.cardSurface,
                              borderRadius: BorderRadius.circular(22),
                              border: (isMatched || isMabarMember)
                                  ? Border.all(
                                      color: const Color(0xFF1B7A3E), width: 1.5)
                                  : null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item['schedule'] as String,
                                        style: const TextStyle(
                                          color: AppColors.accentOrange,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: isMatched
                                            ? const Color(0xFF1B7A3E)
                                            : AppColors.maroonGradient,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        isOpponent
                                            ? (isMatched
                                                ? 'SUDAH ADA LAWANNYA'
                                                : item['level'] as String)
                                            : 'SLOT ${participants.length}/$maxPlayers',
                                        style: const TextStyle(
                                          color: AppColors.textWhite,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    if (canCancel) ...[
                                      const SizedBox(width: 6),
                                      InkWell(
                                        onTap: () async {
                                          final err = await ref
                                              .read(challengeListProvider
                                                  .notifier)
                                              .deleteChallenge(
                                                item['id'].toString(),
                                                userId: user.id,
                                              );
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context)
                                              .showSnackBar(
                                            SnackBar(
                                              content: Text(err ??
                                                  'Postingan berhasil dibatalkan.'),
                                            ),
                                          );
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(4),
                                          child: Icon(
                                            Icons.delete_outline_rounded,
                                            color: AppColors.textSecondary,
                                            size: 20,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  item['title'] as String,
                                  style: AppTypography.bodyLarge
                                      .copyWith(fontWeight: FontWeight.w700),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${item['sport']} · ${item['venue']} · ${item['level']}',
                                  style: AppTypography.bodyMedium,
                                ),
                                if ((item['note'] as String).isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    '"${item['note']}"',
                                    style: AppTypography.handwrittenNote
                                        .copyWith(fontSize: 13),
                                  ),
                                ],
                                if (isOpponent &&
                                    isMatched &&
                                    acceptedBy.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF1B7A3E)
                                          .withValues(alpha: 0.2),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.check_circle_rounded,
                                            color: Color(0xFF4ADE80), size: 16),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            'Sudah ada lawannya: $acceptedBy',
                                            style: const TextStyle(
                                              color: Color(0xFF4ADE80),
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (!isOpponent && participants.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  Text(
                                    'Pemain: ${participants.map((p) => (p as Map)['name']).join(', ')}',
                                    style: const TextStyle(
                                      color: Color(0xFF4ADE80),
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 44,
                                        child: ElevatedButton(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: (isMatched ||
                                                    isMyPost ||
                                                    isMabarMember)
                                                ? const Color(0xFF2B120E)
                                                : AppColors.primaryRed,
                                            foregroundColor: AppColors.textWhite,
                                            disabledBackgroundColor:
                                                const Color(0xFF2B120E),
                                            disabledForegroundColor:
                                                Colors.white60,
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          onPressed: (isMatched ||
                                                  isMyPost ||
                                                  isMabarMember)
                                              ? null
                                              : () async {
                                                  final challenger =
                                                      user.name.isEmpty
                                                          ? 'Pemain SportHub'
                                                          : user.name;
                                                  final error = await ref
                                                      .read(
                                                          challengeListProvider
                                                              .notifier)
                                                      .acceptChallenge(
                                                        item['id'].toString(),
                                                        challenger,
                                                        challengerId: user.id,
                                                      );
                                                  if (!context.mounted) return;
                                                  if (error != null) {
                                                    ScaffoldMessenger.of(
                                                            context)
                                                        .showSnackBar(
                                                      SnackBar(
                                                        backgroundColor:
                                                            AppColors.primaryRed,
                                                        content: Text(error),
                                                      ),
                                                    );
                                                    return;
                                                  }
                                                  ScaffoldMessenger.of(context)
                                                      .showSnackBar(
                                                    SnackBar(
                                                      content: Text(
                                                        isOpponent
                                                            ? 'Tantangan diterima! Sekarang kamu bisa chat lawan.'
                                                            : 'Berhasil bergabung ke sesi mabar!',
                                                      ),
                                                    ),
                                                  );
                                                },
                                          child: Text(
                                            isOpponent
                                                ? (isMatched
                                                    ? 'Sudah Ada Lawannya'
                                                    : isMyPost
                                                        ? 'Menunggu Lawan...'
                                                        : 'Terima Tantangan')
                                                : (isMabarMember
                                                    ? 'Sudah Tergabung'
                                                    : isMatched
                                                        ? 'Kuota Penuh'
                                                        : 'Ikut Gabung'),
                                            style: AppTypography.labelButton,
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (canChat) ...[
                                      const SizedBox(width: 10),
                                      SizedBox(
                                        height: 44,
                                        child: ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor:
                                                const Color(0xFF1B7A3E),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                            ),
                                          ),
                                          onPressed: () {
                                            Navigator.push(
                                              context,
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    ChallengeChatScreen(
                                                        challenge: item),
                                              ),
                                            );
                                          },
                                          icon: const Icon(
                                              Icons.chat_bubble_rounded,
                                              size: 16),
                                          label: Text(isOpponent
                                              ? 'Chat Lawan'
                                              : 'Chat Grup'),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trip_planner_app/features/messaging/presentation/controllers/messaging_controller.dart';

void main() {
  test('MessagingController sends message, reacts, and marks thread read', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final notifier = container.read(messagingControllerProvider.notifier);
    final initialThreads = container.read(messagingControllerProvider).threads;
    final targetId = initialThreads.first.id;

    notifier.markThreadRead(targetId);
    expect(
      container
          .read(messagingControllerProvider)
          .threads
          .firstWhere((t) => t.id == targetId)
          .unreadCount,
      0,
    );

    notifier.sendMessage(targetId, 'Jai Ambe!');
    final updatedThread = container
        .read(messagingControllerProvider)
        .threads
        .firstWhere((t) => t.id == targetId);
    expect(updatedThread.lastMessage?.text, 'Jai Ambe!');
    expect(updatedThread.lastMessage?.isMe, isTrue);

    final msgId = updatedThread.lastMessage!.id;
    notifier.reactToMessage(targetId, msgId, '❤️');
    expect(
      container
          .read(messagingControllerProvider)
          .threads
          .firstWhere((t) => t.id == targetId)
          .lastMessage
          ?.reaction,
      '❤️',
    );
  });
}

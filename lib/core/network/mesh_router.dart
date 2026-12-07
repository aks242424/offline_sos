import '../models/sos_message.dart';

class MeshRelayDecision {
  final bool shouldDeliverLocally;
  final bool isDuplicate;
  final bool isTombstoned;
  final SosMessage? forwardedMessage;
  final int maxAllowedHops;

  const MeshRelayDecision({
    required this.shouldDeliverLocally,
    required this.isDuplicate,
    required this.isTombstoned,
    required this.forwardedMessage,
    required this.maxAllowedHops,
  });
}

class MeshRouter {
  /// Adapts hop TTL between 3 and 7 so alerts travel farther in sparse meshes
  /// while limiting broadcast flooding when many peers are connected.
  static int computeMaxHops({
    required bool isAlert,
    required int connectedPeerCount,
  }) {
    int baseHops = isAlert ? 6 : 4;
    if (connectedPeerCount >= 4) {
      baseHops -= 1;
    } else if (connectedPeerCount <= 1) {
      baseHops += 1;
    }
    return baseHops.clamp(3, 7);
  }

  /// Filters tombstoned/duplicate messages and decides local delivery & relay.
  static MeshRelayDecision evaluateIncoming({
    required SosMessage message,
    required String localDisplayIdentity,
    required String fallbackNodeId,
    required int connectedPeerCount,
    required Set<String> seenIds,
    required Set<String> deletedIds,
  }) {
    final maxAllowedHops = computeMaxHops(
      isAlert: message.isAlertItem,
      connectedPeerCount: connectedPeerCount,
    );

    final isTombstoned = deletedIds.contains(message.messageId);
    final isDuplicate = seenIds.contains(message.messageId);

    if (isTombstoned || isDuplicate) {
      return MeshRelayDecision(
        shouldDeliverLocally: false,
        isDuplicate: isDuplicate,
        isTombstoned: isTombstoned,
        forwardedMessage: null,
        maxAllowedHops: maxAllowedHops,
      );
    }

    final showInFeed =
        !message.isDirect ||
        message.targetNode == null ||
        message.targetNode == localDisplayIdentity ||
        message.targetNode == fallbackNodeId;

    final canForward = !message.isDirect && message.hopCount < maxAllowedHops;
    final forwarded = canForward
        ? message.copyWith(hopCount: message.hopCount + 1)
        : null;

    return MeshRelayDecision(
      shouldDeliverLocally: showInFeed,
      isDuplicate: false,
      isTombstoned: false,
      forwardedMessage: forwarded,
      maxAllowedHops: maxAllowedHops,
    );
  }

  static SosMessage? preparePeerSyncForward({
    required SosMessage message,
    required int connectedPeerCount,
    required Set<String> deletedIds,
  }) {
    if (message.isArchived || deletedIds.contains(message.messageId)) {
      return null;
    }
    final maxAllowedHops = computeMaxHops(
      isAlert: message.isAlertItem,
      connectedPeerCount: connectedPeerCount,
    );
    if (!message.isDirect && message.hopCount < maxAllowedHops) {
      return message.copyWith(hopCount: message.hopCount + 1);
    }
    return null;
  }
}

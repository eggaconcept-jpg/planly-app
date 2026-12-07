import 'dart:async';

import 'peer_service.dart';
import 'task_database.dart';

/// Keeps the whole local Worklio workspace synchronized with all devices
/// connected to the same invitation room. Cloudflare only relays live packets.
class WorkspaceSyncService {
  WorkspaceSyncService._();

  static final WorkspaceSyncService instance = WorkspaceSyncService._();

  PlanlyPeerService? _peer;
  StreamSubscription<Map<String, dynamic>>? _messages;
  StreamSubscription<String>? _events;
  StreamSubscription<void>? _databaseChanges;
  String? _workspaceId;
  bool _sending = false;
  bool _sendPending = false;
  bool _sentInitialMergeReply = false;

  bool get isConnected => _peer?.isConnectedToRoom ?? false;

  Future<void> connect({
    required TaskDatabase database,
    required String signalingUrl,
    required String workspaceId,
  }) async {
    if (_workspaceId == workspaceId && isConnected) {
      await _broadcast(database);
      return;
    }
    await disconnect();
    _workspaceId = workspaceId;
    _sentInitialMergeReply = false;
    final peer = PlanlyPeerService(signalingBaseUrl: signalingUrl);
    _peer = peer;

    _messages = peer.messages.listen((packet) async {
      if (packet['type'] != 'snapshot' || packet['snapshot'] is! Map) return;
      final snapshot = Map<String, dynamic>.from(packet['snapshot'] as Map);
      if (snapshot['workspace_id'] != _workspaceId) return;
      try {
        await database.mergeWorkspaceSnapshot(snapshot);
        // Return the merged state once so tasks already on the joining
        // device are included in the common workspace as well.
        if (!_sentInitialMergeReply) {
          _sentInitialMergeReply = true;
          unawaited(_broadcast(database));
        }
      } catch (_) {
        // Ignore malformed or unrelated workspace packets.
      }
    });

    _events = peer.peerEvents.listen((event) {
      if (event.startsWith('data-open:')) {
        unawaited(_broadcast(database));
      }
    });

    _databaseChanges = database.changes.listen((_) {
      unawaited(_broadcast(database));
    });

    await peer.joinRoom(workspaceId);
  }

  Future<void> _broadcast(TaskDatabase database) async {
    final peer = _peer;
    if (peer == null || !peer.isConnectedToRoom) return;
    _sendPending = true;
    if (_sending) return;
    _sending = true;
    try {
      while (_sendPending && identical(peer, _peer) && peer.isConnectedToRoom) {
        _sendPending = false;
        final snapshot = await database.getWorkspaceSnapshot();
        await peer.sendProjectPacket({'type': 'snapshot', 'snapshot': snapshot});
      }
    } catch (_) {
      // A temporary connection or serialization issue must not block local work.
    } finally {
      _sending = false;
    }
  }

  Future<void> disconnect() async {
    await _databaseChanges?.cancel();
    await _messages?.cancel();
    await _events?.cancel();
    _databaseChanges = null;
    _messages = null;
    _events = null;
    final peer = _peer;
    _peer = null;
    _workspaceId = null;
    _sentInitialMergeReply = false;
    if (peer != null) await peer.dispose();
  }
}

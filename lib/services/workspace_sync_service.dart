import 'dart:async';

import 'peer_service.dart';
import 'task_database.dart';

/// Keeps the whole local Worklio workspace synchronized with all devices
/// connected to the same invitation room. Cloudflare restores the last
/// accepted snapshot before allowing a client to publish its local snapshot.
class WorkspaceSyncService {
  WorkspaceSyncService._();

  static final WorkspaceSyncService instance = WorkspaceSyncService._();

  PlanlyPeerService? _peer;
  StreamSubscription<Map<String, dynamic>>? _messages;
  StreamSubscription<void>? _databaseChanges;
  String? _workspaceId;
  Future<void> _incomingQueue = Future<void>.value();
  bool _roomReady = false;
  bool _sending = false;
  bool _sendPending = false;

  bool get isConnected => _peer?.isConnectedToRoom ?? false;

  Future<void> connect({
    required TaskDatabase database,
    required String signalingUrl,
    required String workspaceId,
  }) async {
    if (_workspaceId == workspaceId && isConnected) {
      if (_roomReady) await _broadcast(database);
      return;
    }
    await disconnect();
    _workspaceId = workspaceId;
    _roomReady = false;
    _sendPending = false;
    _incomingQueue = Future<void>.value();
    final peer = PlanlyPeerService(signalingBaseUrl: signalingUrl);
    _peer = peer;

    // WebSocket messages are queued so the restored snapshot is fully merged
    // before the following room-ready packet can trigger our first broadcast.
    _messages = peer.messages.listen((packet) {
      _incomingQueue = _incomingQueue
          .then((_) => _handlePacket(database, packet))
          .catchError((Object _) {
            // Ignore malformed or unrelated workspace packets without
            // poisoning the queue for subsequent valid packets.
          });
    });

    _databaseChanges = database.changes.listen((_) {
      if (_roomReady) unawaited(_broadcast(database));
    });

    await peer.joinRoom(workspaceId);
  }

  Future<void> _handlePacket(
    TaskDatabase database,
    Map<String, dynamic> packet,
  ) async {
    if (packet['type'] == 'snapshot' && packet['snapshot'] is Map) {
      final snapshot = Map<String, dynamic>.from(packet['snapshot'] as Map);
      if (snapshot['workspace_id'] != _workspaceId) return;
      await database.mergeWorkspaceSnapshot(snapshot);
      return;
    }

    if (packet['type'] == 'room-ready' && !_roomReady) {
      // The relay sends any persisted snapshot before this control packet.
      // Only now is it safe to publish the merged local workspace.
      _roomReady = true;
      await _broadcast(database);
    }
  }

  Future<void> _broadcast(TaskDatabase database) async {
    final peer = _peer;
    if (!_roomReady || peer == null || !peer.isConnectedToRoom) return;
    _sendPending = true;
    if (_sending) return;
    _sending = true;
    try {
      while (_sendPending &&
          _roomReady &&
          identical(peer, _peer) &&
          peer.isConnectedToRoom) {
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
    _databaseChanges = null;
    _messages = null;
    await _incomingQueue;
    final peer = _peer;
    _peer = null;
    _workspaceId = null;
    _roomReady = false;
    _sendPending = false;
    if (peer != null) await peer.dispose();
  }
}

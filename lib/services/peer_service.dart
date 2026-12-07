import 'dart:async';
import 'dart:convert';

import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Ephemeral WebSocket relay for Worklio shared-project updates.
/// The relay forwards snapshots to connected participants and does not store them.
class PlanlyPeerService {
  PlanlyPeerService({required this.signalingBaseUrl});

  final String signalingBaseUrl;
  final String peerId = const Uuid().v4();

  WebSocketChannel? _signaling;
  StreamSubscription<dynamic>? _signalingSubscription;
  final StreamController<Map<String, dynamic>> _messages =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _peerEvents = StreamController<String>.broadcast();

  bool _closed = false;

  Stream<Map<String, dynamic>> get messages => _messages.stream;
  Stream<String> get peerEvents => _peerEvents.stream;
  bool get isConnectedToRoom => _signaling != null && !_closed;

  Future<void> joinRoom(String roomCode) async {
    if (_closed) throw StateError('This Worklio connection has been closed.');
    if (!RegExp(r'^[A-Za-z0-9_-]{20,80}$').hasMatch(roomCode)) {
      throw ArgumentError('Invalid invitation code.');
    }
    await leaveRoom();

    final base = Uri.parse(signalingBaseUrl);
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    final uri = base.replace(
      scheme: scheme,
      path: '/$roomCode',
      query: null,
      fragment: null,
    );
    final socket = WebSocketChannel.connect(uri);
    _signaling = socket;
    await socket.ready;
    _signalingSubscription = socket.stream.listen(
      _handleRelayMessage,
      onError: (Object error, StackTrace stack) {
        _peerEvents.add('Relay connection error: $error');
      },
      onDone: () {
        _signaling = null;
        _peerEvents.add('Relay disconnected');
      },
      cancelOnError: false,
    );
    socket.sink.add(jsonEncode({'type': 'hello', 'from': peerId}));
    _peerEvents.add('data-open:relay');
    _peerEvents.add('Connected to Worklio relay');
  }

  void _handleRelayMessage(dynamic raw) {
    if (raw is! String) return;
    Map<String, dynamic> packet;
    try {
      packet = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }

    final type = packet['type'];
    final from = packet['from'] as String?;
    if (type == 'peer-present' || type == 'peer-joined') {
      if (from != null && from != peerId) {
        _peerEvents.add('data-open:$from');
      }
      return;
    }
    if (type == 'project-update' && packet['snapshot'] is Map) {
      _messages.add({
        'type': 'snapshot',
        'snapshot': Map<String, dynamic>.from(packet['snapshot'] as Map),
      });
    }
  }

  Future<void> sendProjectPacket(Map<String, dynamic> packet) async {
    final socket = _signaling;
    if (socket == null || _closed) return;
    if (packet['type'] != 'snapshot' || packet['snapshot'] is! Map) {
      throw ArgumentError('Unsupported Worklio project packet.');
    }
    socket.sink.add(jsonEncode({
      'type': 'project-update',
      'from': peerId,
      'snapshot': packet['snapshot'],
    }));
  }

  Future<void> leaveRoom() async {
    await _signalingSubscription?.cancel();
    _signalingSubscription = null;
    final socket = _signaling;
    _signaling = null;
    if (socket != null) await socket.sink.close();
  }

  Future<void> dispose() async {
    if (_closed) return;
    await leaveRoom();
    _closed = true;
    await _messages.close();
    await _peerEvents.close();
  }
}

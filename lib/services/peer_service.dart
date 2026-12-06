import 'dart:async';
import 'dart:convert';

import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Transient WebRTC transport for Planly shared projects.
///
/// The signaling endpoint only forwards SDP/ICE packets. Project content is
/// sent directly over encrypted WebRTC data channels and is not sent to the
/// signaling service.
class PlanlyPeerService {
  PlanlyPeerService({required this.signalingBaseUrl});

  final String signalingBaseUrl;
  final String peerId = const Uuid().v4();

  WebSocketChannel? _signaling;
  StreamSubscription<dynamic>? _signalingSubscription;
  final Map<String, RTCPeerConnection> _connections = {};
  final Map<String, RTCDataChannel> _channels = {};
  final Map<String, List<RTCIceCandidate>> _pendingCandidates = {};
  final Set<String> _remoteDescriptionReady = {};
  final StreamController<Map<String, dynamic>> _messages =
      StreamController<Map<String, dynamic>>.broadcast();
  final StreamController<String> _peerEvents = StreamController<String>.broadcast();

  String? _roomCode;
  bool _closed = false;

  Stream<Map<String, dynamic>> get messages => _messages.stream;
  Stream<String> get peerEvents => _peerEvents.stream;
  bool get isConnectedToRoom => _signaling != null && !_closed;

  Future<void> joinRoom(String roomCode) async {
    if (_closed) throw StateError('This Planly connection has been closed.');
    if (!RegExp(r'^[A-Za-z0-9_-]{20,80}$').hasMatch(roomCode)) {
      throw ArgumentError('Invalid invitation code.');
    }
    await leaveRoom();
    _roomCode = roomCode;

    final base = Uri.parse(signalingBaseUrl);
    final scheme = base.scheme == 'https' ? 'wss' : 'ws';
    final uri = base.replace(scheme: scheme, path: '/$roomCode', query: null, fragment: null);
    final socket = WebSocketChannel.connect(uri);
    _signaling = socket;
    await socket.ready;
    _signalingSubscription = socket.stream.listen(
      _handleSignal,
      onError: (Object error, StackTrace stack) {
        _peerEvents.add('Signaling connection error: $error');
      },
      onDone: () {
        _peerEvents.add('Signaling disconnected');
      },
      cancelOnError: false,
    );
    _sendSignal({'type': 'hello', 'from': peerId});
    _peerEvents.add('Connected to invitation room');
  }

  void _sendSignal(Map<String, dynamic> packet) {
    final socket = _signaling;
    if (socket == null || _closed) return;
    socket.sink.add(jsonEncode(packet));
  }

  Future<void> _handleSignal(dynamic raw) async {
    if (raw is! String) return;
    Map<String, dynamic> packet;
    try {
      packet = jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final from = packet['from'] as String?;
    final to = packet['to'] as String?;
    if (from == null || from == peerId || (to != null && to != peerId)) return;

    switch (packet['type']) {
      case 'hello':
      case 'peer-present':
        // Deterministic offerer selection prevents both peers creating offers.
        if (peerId.compareTo(from) < 0) {
          await _createOffer(from);
        }
        break;
      case 'offer':
        await _acceptOffer(from, packet['sdp'] as Map<String, dynamic>);
        break;
      case 'answer':
        final connection = _connections[from];
        final sdp = packet['sdp'] as Map<String, dynamic>?;
        if (connection != null && sdp != null) {
          await connection.setRemoteDescription(
            RTCSessionDescription(sdp['sdp'] as String?, sdp['type'] as String?),
          );
          await _flushCandidates(from, connection);
        }
        break;
      case 'ice':
        final connection = _connections[from];
        final candidate = packet['candidate'] as Map<String, dynamic>?;
        if (candidate != null) {
          final ice = RTCIceCandidate(
            candidate['candidate'] as String?,
            candidate['sdpMid'] as String?,
            candidate['sdpMLineIndex'] as int?,
          );
          if (connection == null || !_remoteDescriptionReady.contains(from)) {
            (_pendingCandidates[from] ??= []).add(ice);
          } else {
            await connection.addCandidate(ice);
          }
        }
        break;
    }
  }

  Future<RTCPeerConnection> _createConnection(String remotePeerId) async {
    final existing = _connections[remotePeerId];
    if (existing != null) return existing;

    final connection = await createPeerConnection({
      'sdpSemantics': 'unified-plan',
      'iceServers': [
        {'urls': 'stun:stun.l.google.com:19302'},
        {'urls': 'stun:stun1.l.google.com:19302'},
      ],
    });

    connection.onIceCandidate = (candidate) {
      if (candidate.candidate == null) return;
      _sendSignal({
        'type': 'ice',
        'from': peerId,
        'to': remotePeerId,
        'candidate': candidate.toMap(),
      });
    };
    connection.onDataChannel = (channel) => _registerDataChannel(remotePeerId, channel);
    connection.onConnectionState = (state) {
      _peerEvents.add('$remotePeerId: ${state.name}');
    };
    _connections[remotePeerId] = connection;
    return connection;
  }

  Future<void> _createOffer(String remotePeerId) async {
    final connection = await _createConnection(remotePeerId);
    final channel = await connection.createDataChannel(
      'planly-project',
      RTCDataChannelInit()..ordered = true,
    );
    _registerDataChannel(remotePeerId, channel);
    final offer = await connection.createOffer();
    await connection.setLocalDescription(offer);
    _sendSignal({
      'type': 'offer',
      'from': peerId,
      'to': remotePeerId,
      'sdp': offer.toMap(),
    });
  }

  Future<void> _acceptOffer(
    String remotePeerId,
    Map<String, dynamic> sdp,
  ) async {
    final connection = await _createConnection(remotePeerId);
    await connection.setRemoteDescription(
      RTCSessionDescription(sdp['sdp'] as String?, sdp['type'] as String?),
    );
    await _flushCandidates(remotePeerId, connection);
    final answer = await connection.createAnswer();
    await connection.setLocalDescription(answer);
    _sendSignal({
      'type': 'answer',
      'from': peerId,
      'to': remotePeerId,
      'sdp': answer.toMap(),
    });
  }

  Future<void> _flushCandidates(
    String remotePeerId,
    RTCPeerConnection connection,
  ) async {
    _remoteDescriptionReady.add(remotePeerId);
    final pending = _pendingCandidates.remove(remotePeerId) ?? const [];
    for (final candidate in pending) {
      await connection.addCandidate(candidate);
    }
  }

  void _registerDataChannel(String remotePeerId, RTCDataChannel channel) {
    _channels[remotePeerId] = channel;
    channel.onDataChannelState = (state) {
      if (state == RTCDataChannelState.RTCDataChannelOpen) {
        _peerEvents.add('data-open:$remotePeerId');
      } else {
        _peerEvents.add('$remotePeerId data channel: ${state.name}');
      }
    };
    channel.onMessage = (message) {
      if (message.isBinary) return;
      try {
        final decoded = jsonDecode(message.text);
        if (decoded is Map<String, dynamic>) {
          _messages.add(decoded);
        }
      } catch (_) {
        // Ignore malformed peer packets.
      }
    };
  }

  Future<void> sendProjectPacket(Map<String, dynamic> packet) async {
    final encoded = jsonEncode(packet);
    final sends = <Future<void>>[];
    for (final channel in _channels.values) {
      if (channel.state == RTCDataChannelState.RTCDataChannelOpen) {
        sends.add(channel.send(RTCDataChannelMessage(encoded)));
      }
    }
    await Future.wait(sends);
  }

  Future<void> leaveRoom() async {
    await _signalingSubscription?.cancel();
    _signalingSubscription = null;
    await _signaling?.sink.close();
    _signaling = null;
    for (final channel in _channels.values) {
      await channel.close();
    }
    _channels.clear();
    for (final connection in _connections.values) {
      await connection.close();
      await connection.dispose();
    }
    _connections.clear();
    _pendingCandidates.clear();
    _remoteDescriptionReady.clear();
    _roomCode = null;
  }

  Future<void> dispose() async {
    if (_closed) return;
    await leaveRoom();
    _closed = true;
    await _messages.close();
    await _peerEvents.close();
  }
}

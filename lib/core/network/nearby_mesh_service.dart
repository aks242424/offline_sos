import 'dart:async';
import 'dart:typed_data';

import 'package:nearby_connections/nearby_connections.dart';

typedef MeshEndpointConnected = void Function(
  String endpointId,
  String peerLabel,
);

typedef MeshEndpointDisconnected = void Function(String endpointId);

typedef MeshBytesReceived = void Function(
  String senderEndpointId,
  Uint8List bytes,
);

typedef MeshLogCallback = void Function(String line);

/// Manages Google Nearby Connections (`P2P_CLUSTER`) advertising, discovery,
/// connection tie-breaking, retries, and byte payload delivery.
class NearbyMeshService {
  static const String defaultServiceId = 'com.offlinesos.mesh.v1';
  static const Strategy defaultStrategy = Strategy.P2P_CLUSTER;
  static const int _maxConnectRetries = 3;

  final String serviceId;
  final Strategy strategy;
  final MeshEndpointConnected onPeerConnected;
  final MeshEndpointDisconnected onPeerDisconnected;
  final MeshBytesReceived onBytesReceived;
  final MeshLogCallback? onLog;

  final Map<String, String> _peerLabels = {};
  final Map<String, String> _discoveredPeers = {};
  final Set<String> _requestingPeers = {};
  final Map<String, int> _retryCounts = {};
  final Map<String, Timer> _retryTimers = {};
  bool _startingMesh = false;

  NearbyMeshService({
    this.serviceId = defaultServiceId,
    this.strategy = defaultStrategy,
    required this.onPeerConnected,
    required this.onPeerDisconnected,
    required this.onBytesReceived,
    this.onLog,
  });

  String? labelFor(String endpointId) =>
      _peerLabels[endpointId] ?? _discoveredPeers[endpointId];

  int get discoveredCount => _discoveredPeers.length;

  void clearSessionState() {
    for (final t in _retryTimers.values) {
      t.cancel();
    }
    _retryTimers.clear();
    _retryCounts.clear();
    _discoveredPeers.clear();
    _peerLabels.clear();
    _requestingPeers.clear();
  }

  void _cancelRetry(String endpointId) {
    _retryTimers.remove(endpointId)?.cancel();
  }

  Future<void> _attachPayloadListeners(
    String endpointId,
    String peerLabel,
  ) async {
    _peerLabels[endpointId] = peerLabel;
    try {
      final accepted = await Nearby().acceptConnection(
        endpointId,
        onPayLoadRecieved: (endId, payload) {
          if (payload.type == PayloadType.BYTES && payload.bytes != null) {
            onBytesReceived(endId, payload.bytes!);
          }
        },
        onPayloadTransferUpdate: (endId, update) {
          if (update.status == PayloadStatus.FAILURE) {
            onLog?.call('Payload failed for $endId');
          }
        },
      );
      if (!accepted) {
        onLog?.call('acceptConnection returned false for $endpointId');
      }
    } catch (e) {
      onLog?.call('acceptConnection error ($endpointId): $e');
    }
  }

  bool _shouldInitiateConnection({
    required String localAdvertiserName,
    required String endpointId,
    required String endpointName,
  }) {
    final cmp = localAdvertiserName.compareTo(endpointName);
    if (cmp < 0) return true;
    if (cmp > 0) return false;
    return endpointId.hashCode.isEven;
  }

  void _scheduleRetry({
    required String localAdvertiserName,
    required String endpointId,
    required String endpointName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
    required Duration delay,
  }) {
    if (isAlreadyConnected(endpointId) ||
        !_discoveredPeers.containsKey(endpointId)) {
      return;
    }
    final attempts = _retryCounts[endpointId] ?? 0;
    if (attempts >= _maxConnectRetries) return;
    _cancelRetry(endpointId);
    _retryTimers[endpointId] = Timer(delay, () {
      _retryTimers.remove(endpointId);
      if (isAlreadyConnected(endpointId) ||
          !_discoveredPeers.containsKey(endpointId)) {
        return;
      }
      _retryCounts[endpointId] = attempts + 1;
      unawaited(
        _requestEndpointLink(
          localAdvertiserName: localAdvertiserName,
          endpointId: endpointId,
          endpointName: endpointName,
          isAlreadyConnected: isAlreadyConnected,
          markConnected: markConnected,
          bypassTieBreak: true,
        ),
      );
    });
  }

  Future<void> _requestEndpointLink({
    required String localAdvertiserName,
    required String endpointId,
    required String endpointName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
    bool bypassTieBreak = false,
  }) async {
    if (isAlreadyConnected(endpointId) ||
        _requestingPeers.contains(endpointId)) {
      return;
    }
    if (!bypassTieBreak &&
        !_shouldInitiateConnection(
          localAdvertiserName: localAdvertiserName,
          endpointId: endpointId,
          endpointName: endpointName,
        )) {
      // Let the remote peer initiate first when its name sorts earlier, then fall
      // back to initiating locally if no link completes within 4 seconds.
      _scheduleRetry(
        localAdvertiserName: localAdvertiserName,
        endpointId: endpointId,
        endpointName: endpointName,
        isAlreadyConnected: isAlreadyConnected,
        markConnected: markConnected,
        delay: const Duration(seconds: 4),
      );
      return;
    }

    _requestingPeers.add(endpointId);
    try {
      final requested = await Nearby().requestConnection(
        localAdvertiserName,
        endpointId,
        onConnectionInitiated: (endId, info) {
          unawaited(_attachPayloadListeners(endId, info.endpointName));
        },
        onConnectionResult: (endId, status) {
          _requestingPeers.remove(endId);
          final label = _peerLabels[endId] ?? endpointName;
          if (status == Status.CONNECTED) {
            _cancelRetry(endId);
            _retryCounts.remove(endId);
            markConnected(endId, label);
            onPeerConnected(endId, label);
            onLog?.call('Linked with $label ($endId)');
          } else {
            onLog?.call('Connection result for $label: $status');
            onPeerDisconnected(endId);
            // Let the remote peer initiate first when its name sorts earlier, then fall
      // back to initiating locally if no link completes within 4 seconds.
      _scheduleRetry(
              localAdvertiserName: localAdvertiserName,
              endpointId: endId,
              endpointName: label,
              isAlreadyConnected: isAlreadyConnected,
              markConnected: markConnected,
              delay: const Duration(seconds: 3),
            );
          }
        },
        onDisconnected: (endId) {
          _requestingPeers.remove(endId);
          _cancelRetry(endId);
          onLog?.call('Disconnected from $endId');
          onPeerDisconnected(endId);
        },
      );
      if (!requested) {
        _requestingPeers.remove(endpointId);
        onLog?.call('requestConnection returned false for $endpointId');
      }
    } catch (e) {
      _requestingPeers.remove(endpointId);
      final errStr = e.toString();
      // Status 8003 (STATUS_ALREADY_CONNECTED_TO_ENDPOINT) means the peer linked first.
      if (errStr.contains('8003')) {
        _cancelRetry(endpointId);
        _retryCounts.remove(endpointId);
        final label = _peerLabels[endpointId] ?? endpointName;
        markConnected(endpointId, label);
        onPeerConnected(endpointId, label);
      } else {
        onLog?.call('requestConnection error ($endpointId): $errStr');
        // Let the remote peer initiate first when its name sorts earlier, then fall
      // back to initiating locally if no link completes within 4 seconds.
      _scheduleRetry(
          localAdvertiserName: localAdvertiserName,
          endpointId: endpointId,
          endpointName: endpointName,
          isAlreadyConnected: isAlreadyConnected,
          markConnected: markConnected,
          delay: const Duration(seconds: 3),
        );
      }
    }
  }

  Future<void> startMesh({
    required String localAdvertiserName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
  }) async {
    if (_startingMesh) return;
    _startingMesh = true;
    try {
      clearSessionState();
      await stopAll();
      // Allow Android BLE / Wi-Fi Direct stack time to release previous radio handles.
      await Future<void>.delayed(const Duration(milliseconds: 450));

      for (int attempt = 0; attempt < 2; attempt++) {
        try {
          await _startAdvertisingAndDiscoveryOnce(
            localAdvertiserName: localAdvertiserName,
            isAlreadyConnected: isAlreadyConnected,
            markConnected: markConnected,
          );
          return;
        } catch (e) {
          final err = e.toString();
          final transientRadio =
              err.contains('8007') ||
              err.contains('STATUS_RADIO_ERROR') ||
              err.contains('8001') ||
              err.contains('8002');
          if (attempt == 0 && transientRadio) {
            onLog?.call('Nearby radio settling after $err — retrying once...');
            await stopAll();
            await Future<void>.delayed(const Duration(milliseconds: 900));
            continue;
          }
          rethrow;
        }
      }
    } finally {
      _startingMesh = false;
    }
  }

  Future<void> _startAdvertisingAndDiscoveryOnce({
    required String localAdvertiserName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
  }) async {
    final advOk = await Nearby().startAdvertising(
      localAdvertiserName,
      strategy,
      serviceId: serviceId,
      onConnectionInitiated: (id, info) {
        unawaited(_attachPayloadListeners(id, info.endpointName));
      },
      onConnectionResult: (id, status) {
        _requestingPeers.remove(id);
        final label = _peerLabels[id] ?? id;
        if (status == Status.CONNECTED) {
          _cancelRetry(id);
          _retryCounts.remove(id);
          markConnected(id, label);
          onPeerConnected(id, label);
          onLog?.call('Advertiser linked with $label ($id)');
        } else {
          onLog?.call('Advertiser result for $label: $status');
          onPeerDisconnected(id);
        }
      },
      onDisconnected: (id) {
        _requestingPeers.remove(id);
        _cancelRetry(id);
        onPeerDisconnected(id);
      },
    );

    final discOk = await Nearby().startDiscovery(
      localAdvertiserName,
      strategy,
      serviceId: serviceId,
      onEndpointFound: (id, name, sId) {
        onLog?.call('Discovered peer: $name ($id)');
        _discoveredPeers[id] = name;
        _peerLabels[id] = name;
        unawaited(
          _requestEndpointLink(
            localAdvertiserName: localAdvertiserName,
            endpointId: id,
            endpointName: name,
            isAlreadyConnected: isAlreadyConnected,
            markConnected: markConnected,
          ),
        );
      },
      onEndpointLost: (id) {
        if (id == null) return;
        onLog?.call('Lost endpoint: $id');
        _discoveredPeers.remove(id);
        _requestingPeers.remove(id);
        _cancelRetry(id);
      },
    );

    if (!advOk || !discOk) {
      await stopAll();
      throw StateError(
        'Nearby radios failed to start (advertising=$advOk, discovery=$discOk)',
      );
    }
  }

  Future<void> pauseDiscoveryAndAdvertising() async {
    try {
      await Nearby().stopAdvertising();
    } catch (_) {}
    try {
      await Nearby().stopDiscovery();
    } catch (_) {}
  }

  Future<void> sendBytes(String endpointId, Uint8List bytes) {
    return Nearby().sendBytesPayload(endpointId, bytes);
  }

  Future<void> stopAll() async {
    try {
      await Nearby().stopAllEndpoints();
    } catch (_) {}
    try {
      await Nearby().stopAdvertising();
    } catch (_) {}
    try {
      await Nearby().stopDiscovery();
    } catch (_) {}
  }
}

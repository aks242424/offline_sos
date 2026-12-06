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

class NearbyMeshService {
  static const String defaultServiceId = 'com.offlinesos.mesh.v1';
  static const Strategy defaultStrategy = Strategy.P2P_CLUSTER;

  final String serviceId;
  final Strategy strategy;
  final MeshEndpointConnected onPeerConnected;
  final MeshEndpointDisconnected onPeerDisconnected;
  final MeshBytesReceived onBytesReceived;
  final MeshLogCallback? onLog;

  final Map<String, String> _peerLabels = {};
  final Set<String> _requestingPeers = {};

  NearbyMeshService({
    this.serviceId = defaultServiceId,
    this.strategy = defaultStrategy,
    required this.onPeerConnected,
    required this.onPeerDisconnected,
    required this.onBytesReceived,
    this.onLog,
  });

  String? labelFor(String endpointId) => _peerLabels[endpointId];

  void clearSessionState() {
    _peerLabels.clear();
    _requestingPeers.clear();
  }

  void _attachPayloadListeners(String endpointId, String peerLabel) {
    _peerLabels[endpointId] = peerLabel;
    Nearby().acceptConnection(
      endpointId,
      onPayLoadRecieved: (endId, payload) {
        if (payload.type == PayloadType.BYTES && payload.bytes != null) {
          onBytesReceived(endId, payload.bytes!);
        }
      },
      onPayloadTransferUpdate: (endId, update) {
        if (update.status == PayloadStatus.SUCCESS) {
          onLog?.call('Delivered payload to $endId');
        } else if (update.status == PayloadStatus.FAILURE) {
          onLog?.call('Payload failed for $endId');
        }
      },
    );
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

  Future<void> _requestEndpointLink({
    required String localAdvertiserName,
    required String endpointId,
    required String endpointName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
  }) async {
    if (isAlreadyConnected(endpointId) ||
        _requestingPeers.contains(endpointId)) {
      return;
    }
    if (!_shouldInitiateConnection(
      localAdvertiserName: localAdvertiserName,
      endpointId: endpointId,
      endpointName: endpointName,
    )) {
      return;
    }

    _requestingPeers.add(endpointId);
    try {
      await Nearby().requestConnection(
        localAdvertiserName,
        endpointId,
        onConnectionInitiated: (endId, info) {
          _attachPayloadListeners(endId, info.endpointName);
        },
        onConnectionResult: (endId, status) {
          _requestingPeers.remove(endId);
          final label = _peerLabels[endId] ?? endpointName;
          if (status == Status.CONNECTED) {
            markConnected(endId, label);
            onPeerConnected(endId, label);
            onLog?.call('Linked with $label ($endId)');
          } else {
            onLog?.call('Connection result for $label: $status');
            onPeerDisconnected(endId);
          }
        },
        onDisconnected: (endId) {
          _requestingPeers.remove(endId);
          onLog?.call('Disconnected from $endId');
          onPeerDisconnected(endId);
        },
      );
    } catch (e) {
      _requestingPeers.remove(endpointId);
      final errStr = e.toString();
      if (errStr.contains('8003')) {
        final label = _peerLabels[endpointId] ?? endpointName;
        markConnected(endpointId, label);
        onPeerConnected(endpointId, label);
      } else {
        onLog?.call('requestConnection error ($endpointId): $errStr');
      }
    }
  }

  Future<void> startMesh({
    required String localAdvertiserName,
    required bool Function(String id) isAlreadyConnected,
    required void Function(String id, String label) markConnected,
  }) async {
    clearSessionState();
    await stopAll();
    await Future<void>.delayed(const Duration(milliseconds: 250));

    await Nearby().startAdvertising(
      localAdvertiserName,
      strategy,
      serviceId: serviceId,
      onConnectionInitiated: (id, info) {
        _attachPayloadListeners(id, info.endpointName);
      },
      onConnectionResult: (id, status) {
        _requestingPeers.remove(id);
        final label = _peerLabels[id] ?? id;
        if (status == Status.CONNECTED) {
          markConnected(id, label);
          onPeerConnected(id, label);
        } else {
          onLog?.call('Advertiser result for $label: $status');
          onPeerDisconnected(id);
        }
      },
      onDisconnected: (id) {
        _requestingPeers.remove(id);
        onPeerDisconnected(id);
      },
    );

    await Nearby().startDiscovery(
      localAdvertiserName,
      strategy,
      serviceId: serviceId,
      onEndpointFound: (id, name, sId) {
        _peerLabels[id] = name;
        _requestEndpointLink(
          localAdvertiserName: localAdvertiserName,
          endpointId: id,
          endpointName: name,
          isAlreadyConnected: isAlreadyConnected,
          markConnected: markConnected,
        );
      },
      onEndpointLost: (id) {
        _requestingPeers.remove(id);
      },
    );
  }

  Future<void> pauseDiscoveryAndAdvertising() async {
    await Nearby().stopAdvertising();
    await Nearby().stopDiscovery();
  }

  Future<void> sendBytes(String endpointId, Uint8List bytes) {
    return Nearby().sendBytesPayload(endpointId, bytes);
  }

  Future<void> stopAll() async {
    await Nearby().stopAllEndpoints();
    await Nearby().stopAdvertising();
    await Nearby().stopDiscovery();
  }
}

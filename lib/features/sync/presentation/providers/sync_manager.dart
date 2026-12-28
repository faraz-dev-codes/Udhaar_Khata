
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:udhaar_khata/features/sync/presentation/providers/connectivity_provider.dart';
import 'package:udhaar_khata/features/sync/presentation/providers/sync_provider.dart';

class SyncManager extends ConsumerStatefulWidget {
  final String ownerUid;
  final Widget child;

  const SyncManager({
    super.key,
    required this.ownerUid,
    required this.child,
  });

  @override
  ConsumerState<SyncManager> createState() => _SyncManagerState();
}

class _SyncManagerState extends ConsumerState<SyncManager>
    with WidgetsBindingObserver {
  bool _syncInProgress = false;
  bool _syncRequested = false;
  bool _initialSyncAttempted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _runSync() async {
    if (_syncInProgress) {
      _syncRequested = true;
      return;
    }

    _syncInProgress = true;
    _initialSyncAttempted = true;

    try {
      final syncService = ref.read(syncServiceProvider);
      await syncService.syncPendingJobs(widget.ownerUid);
    } catch (error) {
      debugPrint('Automatic sync error: $error');
    } finally {
      _syncInProgress = false;

      if (_syncRequested && mounted) {
        _syncRequested = false;
        await _runSync();
      }
    }
  }

  Future<void> _checkConnectionAndSync() async {
    try {
      final service = ref.read(connectivityServiceProvider);
      final connected = await service.hasNetworkConnection();

      if (connected && mounted) {
        await _runSync();
      }
    } catch (error) {
      debugPrint('Connection check error: $error');
    }
  }

  bool _belongsToOwner(String payloadJson) {
    try {
      final payload =
      jsonDecode(payloadJson) as Map<String, dynamic>;

      return payload['ownerUid'] == widget.ownerUid;
    } catch (_) {
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkConnectionAndSync();
    }
  }

  @override
  Widget build(BuildContext context) {
    final connection = ref.watch(connectionStatusProvider);

    ref.listen(
      pendingSyncJobsProvider,
          (previous, next) {
        final currentJobs = next.asData?.value ?? [];
        final previousJobs = previous?.asData?.value ?? [];

        final previousIds =
        previousJobs.map((job) => job.id).toSet();

        final hasNewJob = currentJobs.any((job) {
          return !previousIds.contains(job.id) &&
              _belongsToOwner(job.payloadJson);
        });

        if (hasNewJob && connection.asData?.value == true) {
          _runSync();
        }
      },
    );

    ref.listen(
      connectionStatusProvider,
          (previous, next) {
        final connected = next.asData?.value == true;
        final previouslyConnected =
            previous?.asData?.value == true;

        if (connected && !previouslyConnected) {
          _runSync();
        }
      },
    );

    if (connection.asData?.value == true &&
        !_initialSyncAttempted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _runSync();
        }
      });
    }

    return widget.child;
  }
}

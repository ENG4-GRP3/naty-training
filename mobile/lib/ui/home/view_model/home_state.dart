import 'package:freezed_annotation/freezed_annotation.dart';

part 'home_state.freezed.dart';

/// Result of probing the API from this device.
enum BackendProbeStatus { idle, checking, reachable, unreachable }

@freezed
abstract class HomeState with _$HomeState {
  const factory HomeState({
    @Default(BackendProbeStatus.idle) BackendProbeStatus probe,

    /// Reachable URL, or the reason the probe failed.
    String? detail,
  }) = _HomeState;

  const HomeState._();

  bool get isChecking => probe == BackendProbeStatus.checking;
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'stepper_state.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Notifier for managing stepper state

@ProviderFor(StepperNotifier)
final stepperProvider = StepperNotifierProvider._();

/// Notifier for managing stepper state
final class StepperNotifierProvider
    extends $NotifierProvider<StepperNotifier, StepperState> {
  /// Notifier for managing stepper state
  StepperNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'stepperProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$stepperNotifierHash();

  @$internal
  @override
  StepperNotifier create() => StepperNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(StepperState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<StepperState>(value),
    );
  }
}

String _$stepperNotifierHash() => r'c04fc0f7ae0b3224a6673b82f49a7afee834283e';

/// Notifier for managing stepper state

abstract class _$StepperNotifier extends $Notifier<StepperState> {
  StepperState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<StepperState, StepperState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<StepperState, StepperState>,
              StepperState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'farm_data_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Farm data provider

@ProviderFor(FarmDataNotifier)
final farmDataProvider = FarmDataNotifierProvider._();

/// Farm data provider
final class FarmDataNotifierProvider
    extends $NotifierProvider<FarmDataNotifier, FarmData> {
  /// Farm data provider
  FarmDataNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'farmDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$farmDataNotifierHash();

  @$internal
  @override
  FarmDataNotifier create() => FarmDataNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(FarmData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<FarmData>(value),
    );
  }
}

String _$farmDataNotifierHash() => r'e91894a1c3ba3a77516def5601fae18933a236fc';

/// Farm data provider

abstract class _$FarmDataNotifier extends $Notifier<FarmData> {
  FarmData build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<FarmData, FarmData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<FarmData, FarmData>,
              FarmData,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

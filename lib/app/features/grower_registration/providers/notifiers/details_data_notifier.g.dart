// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'details_data_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Details data provider

@ProviderFor(DetailsDataNotifier)
final detailsDataProvider = DetailsDataNotifierProvider._();

/// Details data provider
final class DetailsDataNotifierProvider
    extends $NotifierProvider<DetailsDataNotifier, DetailsData> {
  /// Details data provider
  DetailsDataNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'detailsDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$detailsDataNotifierHash();

  @$internal
  @override
  DetailsDataNotifier create() => DetailsDataNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DetailsData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DetailsData>(value),
    );
  }
}

String _$detailsDataNotifierHash() =>
    r'1e3dfaee0f2db6818606ad7a6612e715077d2b17';

/// Details data provider

abstract class _$DetailsDataNotifier extends $Notifier<DetailsData> {
  DetailsData build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DetailsData, DetailsData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DetailsData, DetailsData>,
              DetailsData,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

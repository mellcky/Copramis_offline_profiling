// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_data_notifier.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Profile data provider

@ProviderFor(ProfileDataNotifier)
final profileDataProvider = ProfileDataNotifierProvider._();

/// Profile data provider
final class ProfileDataNotifierProvider
    extends $NotifierProvider<ProfileDataNotifier, ProfileData> {
  /// Profile data provider
  ProfileDataNotifierProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'profileDataProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$profileDataNotifierHash();

  @$internal
  @override
  ProfileDataNotifier create() => ProfileDataNotifier();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ProfileData value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ProfileData>(value),
    );
  }
}

String _$profileDataNotifierHash() =>
    r'ac7d894766820e9ab38a43dccd1bbd0e6dc22398';

/// Profile data provider

abstract class _$ProfileDataNotifier extends $Notifier<ProfileData> {
  ProfileData build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ProfileData, ProfileData>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ProfileData, ProfileData>,
              ProfileData,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

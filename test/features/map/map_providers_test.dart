import 'package:flutter_test/flutter_test.dart';
import 'package:sustainabowl_mobile/features/map/presentation/providers/addresses_provider.dart';
import 'package:sustainabowl_mobile/features/map/presentation/providers/location_picker_provider.dart';
import 'package:sustainabowl_mobile/features/map/presentation/providers/map_provider.dart';
import 'package:latlong2/latlong.dart';

import 'fake_map_repository.dart';

void main() {
  test('map provider loads options, default address, and tenants', () async {
    final repository = FakeMapRepository()
      ..addresses = [address(), address(id: 2, label: 'Kantor', main: false)];
    final provider = MapProvider(repository, loadDefaultAddress: true);

    await provider.start();

    expect(provider.options?.cities, contains('Depok'));
    expect(provider.defaultAddress?.label, 'Rumah');
    expect(provider.tenants, hasLength(2));
    expect(provider.isLoading, isFalse);
  });

  test('guests do not load addresses', () async {
    final repository = FakeMapRepository()..addresses = [address()];
    final provider = MapProvider(repository);

    await provider.start();

    expect(provider.defaultAddress, isNull);
  });

  test(
    'default address toggles the distance center and clears radius',
    () async {
      final repository = FakeMapRepository()..addresses = [address()];
      final provider = MapProvider(repository, loadDefaultAddress: true);
      await provider.start();

      await provider.toggleDefaultAddressCenter();
      expect(repository.tenantQueries.last.center, address().point);
      expect(repository.tenantQueries.last.centerLabel, 'Rumah');

      await provider.applyFilters(provider.filters.copyWith(radiusKm: () => 3));
      await provider.toggleDefaultAddressCenter();
      expect(repository.tenantQueries.last.center, isNull);
      expect(repository.tenantQueries.last.radiusKm, isNull);
    },
  );

  test(
    'selection is cleared when the tenant disappears after filtering',
    () async {
      final repository = FakeMapRepository();
      final provider = MapProvider(repository);
      await provider.start();
      provider.select(2);
      expect(provider.selectedTenant?.name, 'Salad Depok');

      repository.tenants = [tenant()];
      await provider.applyFilters(provider.filters.copyWith(query: 'green'));

      expect(provider.selectedTenant, isNull);
      expect(repository.tenantQueries.last.toQuery(), {'q': 'green'});
    },
  );

  test('addresses provider reloads after set default and delete', () async {
    final repository = FakeMapRepository()
      ..addresses = [address(), address(id: 2, label: 'Kantor', main: false)];
    final provider = AddressesProvider(repository);
    await provider.load();

    await provider.setDefault(2);
    expect(
      provider.addresses.where((item) => item.isDefault).single.label,
      'Kantor',
    );

    await provider.delete(1);
    expect(provider.addresses.map((item) => item.id), [2]);
    expect(provider.busyId, isNull);
  });

  test('location picker ignores short queries and resolves pins', () async {
    final picker = LocationPickerProvider(FakeMapRepository());

    picker.searchChanged('ab');
    expect(picker.results, isEmpty);

    await picker.search('margonda');
    expect(picker.results.single.name, 'Margonda');

    picker.choosePlace(picker.results.single);
    expect(picker.point, const LatLng(-6.37, 106.83));
    expect(picker.results, isEmpty);

    final place = await picker.pinAt(const LatLng(-6.2, 106.8));
    expect(place?.displayName, 'Jl. Hasil Reverse No. 1, Depok');
    expect(picker.point, const LatLng(-6.2, 106.8));
    picker.dispose();
  });
}

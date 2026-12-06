class AppRoutes {
  const AppRoutes._();

  static const landing = '/';
  static const accounts = '/accounts';
  static const catalog = '/catalog';
  static const orders = '/orders';
  static const map = '/map';
  static const mapAddresses = '/map/addresses';
  static const mapNewAddress = '/map/addresses/new';
  static const mapTenantLocation = '/map/tenant-location';
  static const reviews = '/reviews';
  static const menuReviews = 'menuReviews';

  static String mapEditAddress(int id) => '/map/addresses/$id/edit';
}

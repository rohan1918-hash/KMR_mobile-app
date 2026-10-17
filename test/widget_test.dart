import 'package:flutter_test/flutter_test.dart';
import 'package:kmr_marketplace/core/app_config/app_config.dart';
import 'package:kmr_marketplace/core/widgets/brand_widgets.dart';

void main() {
  test('version comparison drives force-update', () {
    expect(AppConfig.compareVersions('1.0.0', '1.0.1'), -1);
    expect(AppConfig.compareVersions('1.2.0', '1.10.0'), -1);
    expect(AppConfig.compareVersions('2.0.0+7', '2.0.0'), 0);
    expect(AppConfig.compareVersions('1.0.10', '1.0.9'), 1);
  });

  test('rupees formats Indian grouping and paise', () {
    expect(rupees(1299), '₹1,299');
    expect(rupees(125000), '₹1,25,000');
    expect(rupees(49.5), '₹49.50');
  });
}

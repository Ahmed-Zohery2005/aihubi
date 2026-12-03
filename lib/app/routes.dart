import 'package:aihubi/core/catalog/domain/catalog_models.dart';

/// Route locations. Screens navigate with these helpers only.
abstract final class AppRoutes {
  static const deck = '/';
  static const modalityPattern = '/rank/:modality';
  static const compare = '/compare';
  static const sources = '/sources';

  static String modality(Modality modality) => '/rank/${modality.name}';
}

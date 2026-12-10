import 'dart:convert';

import 'package:flutter/services.dart' show AssetManifest, rootBundle;

import '../art_index.dart';
import '../assets.dart';
import 'models.dart';

abstract class ContentRepository {
  Future<Catalog> load();
}

/// Loads the catalog bundled with the app. Downloaded packs would be merged
/// in here later.
class BundledContentRepository implements ContentRepository {
  const BundledContentRepository();

  @override
  Future<Catalog> load() async {
    final raw = await rootBundle.loadString(catalogAsset);
    final catalog = Catalog.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    // Words whose art has not been delivered yet stay out of the app.
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final art = ArtIndex(manifest.listAssets());
    return catalog.drawnOnly(art.hasWordArt);
  }
}

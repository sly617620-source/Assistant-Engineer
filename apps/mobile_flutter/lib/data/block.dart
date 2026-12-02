/// نموذج البلوك كما تعيده الواجهة.
class Block {
  const Block({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.tags,
    required this.unit,
    required this.license,
    required this.software,
    required this.minVersion,
    required this.version,
    required this.views,
    required this.isFree,
  });

  final String id, nameAr, nameEn, category, unit, license, software, minVersion, version;
  final List<String> tags, views;
  final bool isFree;

  factory Block.fromJson(Map<String, dynamic> j) => Block(
        id: j['id'] as String,
        nameAr: j['name_ar'] as String,
        nameEn: j['name_en'] as String,
        category: j['category'] as String,
        tags: List<String>.from(j['tags'] as List),
        unit: j['unit'] as String,
        license: j['license'] as String,
        software: j['software'] as String,
        minVersion: j['min_version'] as String,
        version: j['version'] as String,
        views: List<String>.from(j['views'] as List),
        isFree: j['is_free'] as bool,
      );
}

const categoryNames = <String, String>{
  '': 'الكل',
  'doors': 'أبواب',
  'windows': 'نوافذ',
  'furniture': 'أثاث',
  'sanitary': 'صحية',
  'stairs': 'سلالم',
  'ramps': 'منحدرات',
  'symbols': 'رموز',
};

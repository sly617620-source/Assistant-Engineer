// نموذج بلوك CAD. الحقول مطابقة لما هو مطلوب في المواصفات.
class BlockItem {
  const BlockItem({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.tags,
    required this.software,
    required this.license,
    required this.views,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final String category;
  final List<String> tags;
  // البرنامج والإصدار المتوافق، مثل: AutoCAD 2018 أو أحدث.
  final String software;
  final String license;
  // حالات الرؤية المتاحة: Plan وElevation وSection.
  final List<String> views;
}

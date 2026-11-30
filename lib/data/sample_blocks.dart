import '../models/block_item.dart';

// بيانات تجريبية فقط. لا تُعتبر محتوى مرخصًا حتى يتم توثيق الترخيص.
const List<BlockItem> sampleBlocks = [
  BlockItem(
    id: 'door-single-01',
    nameAr: 'باب مفرد',
    nameEn: 'Single Door',
    category: 'أبواب',
    tags: ['باب', 'مفرد', 'door'],
    software: 'AutoCAD 2018 أو أحدث',
    license: 'تجريبي - بانتظار الترخيص',
    views: ['Plan', 'Elevation'],
  ),
  BlockItem(
    id: 'window-sliding-01',
    nameAr: 'نافذة منزلقة',
    nameEn: 'Sliding Window',
    category: 'نوافذ',
    tags: ['نافذة', 'منزلقة', 'window'],
    software: 'AutoCAD 2018 أو أحدث',
    license: 'تجريبي - بانتظار الترخيص',
    views: ['Plan', 'Elevation', 'Section'],
  ),
  BlockItem(
    id: 'chair-office-01',
    nameAr: 'كرسي مكتب',
    nameEn: 'Office Chair',
    category: 'أثاث',
    tags: ['كرسي', 'أثاث', 'chair'],
    software: 'AutoCAD 2018 أو أحدث',
    license: 'تجريبي - بانتظار الترخيص',
    views: ['Plan', 'Elevation'],
  ),
  BlockItem(
    id: 'sink-basin-01',
    nameAr: 'حوض غسيل',
    nameEn: 'Wash Basin',
    category: 'تجهيزات صحية',
    tags: ['حوض', 'غسيل', 'صحي', 'basin'],
    software: 'AutoCAD 2018 أو أحدث',
    license: 'تجريبي - بانتظار الترخيص',
    views: ['Plan', 'Elevation'],
  ),
];

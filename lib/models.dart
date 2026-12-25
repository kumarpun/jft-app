class User {
  final int id;
  final String name, email, role;
  User({required this.id, required this.name, required this.email, required this.role});
  factory User.fromJson(Map<String, dynamic> j) =>
      User(id: j['id'], name: j['name'] ?? '', email: j['email'] ?? '', role: j['role'] ?? 'customer');
}

class TestSummary {
  final int id, durationSeconds, questionCount;
  final String title, description, category;
  final String? formUrl, folder;
  final int? bestPercent;
  bool get isForm => formUrl != null && formUrl!.isNotEmpty && questionCount == 0;
  TestSummary.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        description = j['description'] ?? '',
        category = j['category'] ?? '',
        folder = j['folder'],
        durationSeconds = j['durationSeconds'] ?? 0,
        formUrl = j['formUrl'],
        questionCount = j['questionCount'] ?? 0,
        bestPercent = j['bestPercent'];
}

class Announcement {
  final int id, secondsLeft;
  final String title, body;
  final String? imageUrl;
  final bool featured;
  Announcement.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        body = j['body'] ?? '',
        imageUrl = j['imageUrl'],
        featured = j['featured'] == true,
        secondsLeft = (j['secondsLeft'] ?? 0).toInt();
}

class PackageTest {
  final int id;
  final String title;
  final String? category, folder;
  final String? formUrl; // set (with no questions) => a Google Form to open instead of a test
  final int questionCount, durationSeconds;
  PackageTest.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        category = j['category'],
        folder = j['folder'],
        formUrl = j['formUrl'],
        questionCount = j['questionCount'] ?? 0,
        durationSeconds = j['durationSeconds'] ?? 0;
  bool get isForm => formUrl != null && formUrl!.isNotEmpty && questionCount == 0;
}

class Opening {
  final String label;
  final DateTime date; // local midnight of the opening day
  Opening(this.label, this.date);
  static Opening? tryParse(Map<String, dynamic> j) {
    final p = (j['date'] ?? '').toString().split('-');
    if (p.length != 3) return null;
    final y = int.tryParse(p[0]), m = int.tryParse(p[1]), d = int.tryParse(p[2]);
    if (y == null || m == null || d == null) return null;
    return Opening((j['label'] ?? '').toString(), DateTime(y, m, d));
  }
}

class Package {
  final int id, days;
  final String name, description;
  final double price;
  final double? originalPrice;
  final List<PackageTest> tests;
  final List<PdfDoc> pdfs; // come with the package; only listed here, opening one needs the purchase
  final String? myStatus; // pending | active | null
  final List<int> pendingIds; // purchase ids still awaiting admin approval
  /// Set for a grouped paid category: buying it requests a category-wide package.
  final String? category;
  /// Whole categories sold in this package: (sub-category name, set count).
  final List<(String, int)> categories;
  /// Sub-category names of individually added sets (card heading).
  final List<String> setCategories;
  /// Set when the card belongs to exactly one category made by "Copy category" (e.g. 1/2/3 week copies):
  /// cards sharing [linkId] are shown as one card with a choice per length/price, titled by the lowest [linkRank]'s [linkName].
  final String? linkId, linkName;
  final int linkRank;
  Package.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        name = j['name'] ?? '',
        description = j['description'] ?? '',
        days = j['days'] ?? 0,
        price = (j['price'] ?? 0).toDouble(),
        originalPrice = j['originalPrice']?.toDouble(),
        tests = [for (final t in j['tests'] ?? []) PackageTest.fromJson(t)],
        pdfs = [for (final d in j['pdfs'] ?? []) PdfDoc.fromJson(d)],
        myStatus = j['myStatus'],
        pendingIds = [for (final i in j['pendingIds'] ?? []) (i as num).toInt()],
        category = j['category'],
        setCategories = [for (final c in j['setCategories'] ?? []) c.toString()],
        categories = [for (final c in j['categories'] ?? []) (c['name'] as String, (c['sets'] as num).toInt())],
        linkId = j['linkId']?.toString(),
        linkName = j['linkName'],
        linkRank = (j['linkRank'] as num?)?.toInt() ?? 0;

  /// Whether this package sells sets of the category called [name]. The admin's names can differ in spacing
  /// ("KAIGO (JAPANESE)" and "KAIGO (JAPANESE )"), so spaces and letter case don't count.
  bool inCategory(String name) {
    String key(String s) => s.replaceAll(RegExp(r'\s+'), '').toLowerCase();
    final names = [?linkName, ...setCategories, for (final c in categories) c.$1, for (final t in tests) ?t.category];
    return name.isNotEmpty && names.any((n) => key(n) == key(name));
  }
}

class Purchase {
  final int id, packageId, days;
  final String name, status; // active | pending | expired
  final String? title; // current name of the package's only category; null for several, or from an older server
  final int? secondsLeft;
  final List<PackageTest> tests;
  final List<PdfDoc> pdfs; // of the package's categories, only while active
  Purchase.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        packageId = j['packageId'],
        name = j['name'] ?? '',
        title = j['title'],
        days = j['days'] ?? 0,
        status = j['status'] ?? 'expired',
        secondsLeft = (j['secondsLeft'] as num?)?.toInt(),
        tests = [for (final t in j['tests'] ?? []) PackageTest.fromJson(t)],
        pdfs = [for (final d in j['pdfs'] ?? []) PdfDoc.fromJson(d)];
}

class Question {
  final int id, marks;
  final String text;
  final Map<String, String?> options;
  final String? section, videoId, imageUrl;
  Question.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        text = j['text'] ?? '',
        marks = j['marks'] ?? 1,
        section = (j['section'] as String?)?.isEmpty == true ? null : j['section'],
        videoId = (j['videoId'] as String?)?.isEmpty == true ? null : j['videoId'],
        imageUrl = j['imageUrl'],
        options = {for (final k in ['A', 'B', 'C', 'D']) k: (j['options'] ?? {})[k] as String?};
}

class TestPaper {
  final int id, durationSeconds;
  final String title;
  final List<Question> questions;
  TestPaper({required this.id, required this.title, required this.durationSeconds, required this.questions});
}

class ResultSummary {
  final int id, score, total, percent;
  final String title, submittedAt;
  final bool timedOut;
  ResultSummary.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        score = j['score'] ?? 0,
        total = j['total'] ?? 0,
        percent = j['percent'] ?? 0,
        timedOut = j['timedOut'] ?? false,
        submittedAt = '${j['submittedAt'] ?? ''}';
}

class SectionScore {
  final String name;
  final num got, total, percent;
  SectionScore.fromJson(Map<String, dynamic> j)
      : name = j['name'] ?? 'General',
        got = j['got'] ?? 0,
        total = j['total'] ?? 0,
        percent = j['percent'] ?? 0;
}

class AnswerReview {
  final int questionId;
  final String text;
  final Map<String, String?> options;
  final String? selected, correctOption, section, imageUrl, videoId, feedback;
  final bool isCorrect;
  AnswerReview.fromJson(Map<String, dynamic> j)
      : questionId = j['questionId'],
        text = j['text'] ?? '',
        options = {for (final k in ['A', 'B', 'C', 'D']) k: (j['options'] ?? {})[k] as String?},
        selected = j['selected'],
        correctOption = j['correctOption'],
        isCorrect = j['isCorrect'] ?? false,
        section = j['section'],
        imageUrl = j['imageUrl'],
        videoId = j['videoId'],
        feedback = j['feedback'];
}

class ResultDetail {
  final int id, score, total, percent, correct, skipped;
  final String title, submittedAt;
  final bool passed, timedOut;
  final List<SectionScore> sections;
  final List<AnswerReview> answers;
  ResultDetail.fromJson(Map<String, dynamic> j)
      : id = j['result']['id'],
        title = j['result']['title'] ?? '',
        submittedAt = j['result']['submittedAt']?.toString() ?? '',
        score = j['result']['score'] ?? 0,
        total = j['result']['total'] ?? 0,
        percent = j['result']['percent'] ?? 0,
        passed = j['result']['passed'] ?? false,
        timedOut = j['result']['timedOut'] ?? false,
        correct = j['result']['correct'] ?? 0,
        skipped = j['result']['skipped'] ?? 0,
        sections = [for (final s in j['result']['sections'] ?? []) SectionScore.fromJson(s)],
        answers = [for (final a in j['answers'] ?? []) AnswerReview.fromJson(a)];
}

class PurchaseRequest {
  final String status; // pending | active
  final String? whatsappUrl;
  PurchaseRequest(this.status, this.whatsappUrl);
}

class Notif {
  final int id;
  final String kind, title, body;
  final bool read;
  final DateTime? createdAt;
  Notif.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        kind = j['kind'] ?? '',
        title = j['title'] ?? '',
        body = j['body'] ?? '',
        read = j['read'] == true,
        createdAt = DateTime.tryParse('${j['createdAt']}')?.toLocal();
}

/// A PDF the admin shows on the Free Sets tab or added to a category. [url] is relative to the server and needs the Bearer header.
class PdfDoc {
  final int id, size;
  final String title, url;
  final List<String> kinds; // 'learning' and/or 'interview': one PDF can be in both groups; none for a free category's PDF
  final String? category; // free category the PDF belongs to
  PdfDoc.fromJson(Map<String, dynamic> j)
      : id = j['id'],
        title = j['title'] ?? '',
        category = j['category'],
        kinds = j['category'] != null ? const [] : _pdfKinds(j['kinds'] ?? j['kind']),
        size = ((j['size'] ?? 0) as num).toInt(),
        url = j['url'] ?? '/pdf/${j['id']}';
  static List<String> _pdfKinds(Object? raw) {
    final list = raw is List ? raw.map((e) => '$e').toList() : '${raw ?? ''}'.split(',');
    final kinds = ['learning', 'interview'].where(list.contains).toList();
    return kinds.isEmpty ? const ['learning'] : kinds;
  }

  String get sizeLabel => size >= 1024 * 1024 ? '${(size / 1024 / 1024).toStringAsFixed(1)} MB' : '${(size / 1024).round().clamp(1, 1 << 30)} KB';
}

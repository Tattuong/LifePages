enum WishLane { someday, month, done }

class WishStep {
  String text;
  bool done;

  WishStep({required this.text, this.done = false});

  Map<String, dynamic> toJson() => {'text': text, 'done': done};

  factory WishStep.fromJson(Map<String, dynamic> json) => WishStep(
        text: json['text'] as String? ?? '',
        done: json['done'] as bool? ?? false,
      );
}

class Wish {
  final String id;
  String title;
  String subtitle;
  String tagline;
  String why;
  List<WishStep> steps;
  WishLane lane;
  bool favorite;
  int targetMonth;
  String? coverPath;
  String? coverAsset;
  List<String> photos;
  String reflection;
  DateTime? completedAt;
  int tint;

  Wish({
    required this.id,
    required this.title,
    this.subtitle = '',
    this.tagline = '',
    this.why = '',
    List<WishStep>? steps,
    this.lane = WishLane.someday,
    this.favorite = false,
    this.targetMonth = 10,
    this.coverPath,
    this.coverAsset,
    List<String>? photos,
    this.reflection = '',
    this.completedAt,
    this.tint = 0,
  })  : steps = steps ?? [],
        photos = photos ?? [];

  int get doneSteps => steps.where((step) => step.done).length;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'tagline': tagline,
        'why': why,
        'steps': steps.map((step) => step.toJson()).toList(),
        'lane': lane.name,
        'favorite': favorite,
        'targetMonth': targetMonth,
        'coverPath': coverPath,
        'coverAsset': coverAsset,
        'photos': photos,
        'reflection': reflection,
        'completedAt': completedAt?.toIso8601String(),
        'tint': tint,
      };

  factory Wish.fromJson(Map<String, dynamic> json) => Wish(
        id: json['id'] as String,
        title: json['title'] as String? ?? '',
        subtitle: json['subtitle'] as String? ?? '',
        tagline: json['tagline'] as String? ?? '',
        why: json['why'] as String? ?? '',
        steps: [
          for (final step in (json['steps'] as List? ?? const []))
            WishStep.fromJson(Map<String, dynamic>.from(step as Map)),
        ],
        lane: WishLane.values.byName(json['lane'] as String? ?? 'someday'),
        favorite: json['favorite'] as bool? ?? false,
        targetMonth: (json['targetMonth'] as num?)?.toInt() ?? 10,
        coverPath: json['coverPath'] as String?,
        coverAsset: json['coverAsset'] as String?,
        photos: [for (final path in (json['photos'] as List? ?? const [])) path.toString()],
        reflection: json['reflection'] as String? ?? '',
        completedAt: json['completedAt'] == null ? null : DateTime.tryParse(json['completedAt'] as String),
        tint: (json['tint'] as num?)?.toInt() ?? 0,
      );
}

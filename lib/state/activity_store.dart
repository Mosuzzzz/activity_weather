import 'package:flutter/foundation.dart';


class Activity {
    final String id;
    final String title;
    final String date;
    final String detail;
    final String category;

    const Activity({required this.id, required this.title, this.date = '', this.detail = '', this.category = ''});


    Activity copyWith({String? id, String? title,String? date,String? detail, String? category}) {
        return Activity(
        id: id ?? this.id,
        title: title ?? this.title,
        date: date ?? this.date,
        detail: detail ?? this.detail,
        category: category ?? this.category,
        );
      }
  }


class ActivityStore extends ChangeNotifier {
  final List<Activity> _activities = [];

  List<Activity> get activities => List.unmodifiable(_activities);

  void add(Activity activity) {
    _activities.add(activity);
    notifyListeners();
  }

  void update(Activity activity) {
    final index = _activities.indexWhere((item) => item.id == activity.id);
    if (index == -1) return;
    _activities[index] = activity;
    notifyListeners();
  }

  void removeById(String id) {
    final index = _activities.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _activities.removeAt(index);
    notifyListeners();
  }

  Future<void> fakeSubmit({required bool fail}) async {
      await Future.delayed(const Duration(seconds: 1));

      if (fail) {
          throw Exception('Mock submit failed');
        }
    }

}

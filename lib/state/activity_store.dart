import 'package:flutter/foundation.dart';


class Activity {
    final String id;
    final String title;
    final String date;
    final String detail;

    const Activity({required this.id, required this.title, this.date = '', this.detail = ''});


    Activity copyWith({String? id, String? title,String? date,String? detail}) {
        return Activity(
        id: id ?? this.id,
        title: title ?? this.title,
        date: date ?? this.date,
        detail: detail ?? this.detail
        );
      }
  }


class ActivityStore extends ChangeNotifier {
  final List<Activity> _activitys = [];

  List<Activity> get titles => List.unmodifiable(_activitys);

  void add(Activity activity) {
    _activitys.add(activity);
    notifyListeners();
  }

  void updateAt(int index, Activity activity) {
    if (index < 0 || index >= _activitys.length) return;
    _activitys[index] = activity;
    notifyListeners();
  }

  void removeAt(int index) {
    if (index < 0 || index >= _activitys.length) return;
    _activitys.removeAt(index);
    notifyListeners();
  }

  Future<void> fakeSubmit({required bool fail}) async {
      await Future.delayed(const Duration(seconds: 1));

      if (fail) {
          throw Exception('Mock submit failed');
        }
    }

}

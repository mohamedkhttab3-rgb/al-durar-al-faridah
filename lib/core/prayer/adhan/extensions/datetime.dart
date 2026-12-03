extension AdhanDateTimeExtensions on DateTime {
  DateTime copyWith(
      {int? year,
      int? month,
      int? day,
      int? hour,
      int? minute,
      int? second,
      int? millisecond,
      int? microsecond}) {
    return isUtc
        ? DateTime.utc(
            year ?? this.year,
            month ?? this.month,
            day ?? this.day,
            hour ?? this.hour,
            minute ?? this.minute,
            second ?? this.second,
            millisecond ?? this.millisecond,
            microsecond ?? this.microsecond,
          )
        : DateTime(
            year ?? this.year,
            month ?? this.month,
            day ?? this.day,
            hour ?? this.hour,
            minute ?? this.minute,
            second ?? this.second,
            millisecond ?? this.millisecond,
            microsecond ?? this.microsecond,
          );
  }

  int get dayOfYear {
    // تعديل محلي: بداية السنة بنفس نوع التاريخ (UTC أو محلي) حتى لا يختل رقم اليوم في المناطق ذات الإزاحة السالبة.
    final yearStartDate = isUtc ? DateTime.utc(year) : DateTime(year);
    return difference(yearStartDate).inDays + 1;
  }
}

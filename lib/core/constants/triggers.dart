import 'package:flutter/material.dart';

class Trigger {
  final String id;
  final String label;
  final IconData icon;
  const Trigger(this.id, this.label, this.icon);
}

class Triggers {
  static const all = <Trigger>[
    Trigger('academic', 'Akademik', Icons.school_outlined),
    Trigger('work', 'Pekerjaan', Icons.work_outline),
    Trigger('family', 'Keluarga', Icons.family_restroom),
    Trigger('social', 'Relasi sosial', Icons.groups_outlined),
    Trigger('health', 'Kesehatan', Icons.favorite_border),
    Trigger('personal', 'Pribadi', Icons.person_outline),
    Trigger('other', 'Lainnya', Icons.more_horiz),
  ];

  static Trigger byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all.last);
}

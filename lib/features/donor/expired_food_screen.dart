import 'package:flutter/material.dart';

import '../shared/food_list_page.dart';

class ExpiredFoodScreen extends StatelessWidget {
  const ExpiredFoodScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      MyFoodListPage(title: 'Expired Food', empty: 'Nothing has expired. Great job!', where: (f) => f.isExpired);
}

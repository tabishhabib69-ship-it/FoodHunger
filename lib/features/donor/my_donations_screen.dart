import 'package:flutter/material.dart';

import '../shared/food_list_page.dart';

class MyDonationsScreen extends StatelessWidget {
  const MyDonationsScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      MyFoodListPage(title: 'My Donations', empty: 'No donations yet', where: (_) => true);
}

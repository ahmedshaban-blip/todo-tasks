import 'package:material_ui/material_ui.dart';

import 'package:todo_tasks/core/constants/app_info.dart';

/// The app's icon and name above the sign-in card.
class SignInHeader extends StatelessWidget {
  const SignInHeader({super.key});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Image.asset(
            'assets/icon/app_icon.png',
            width: 34,
            height: 34,
            filterQuality: FilterQuality.medium,
          ),
        ),
        const SizedBox(width: 10),
        Text(AppInfo.name, style: textTheme.titleLarge),
      ],
    );
  }
}

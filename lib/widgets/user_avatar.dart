import 'package:flutter/material.dart';

import '../core/services/text_safe.dart';

/// One way of drawing a person, used everywhere a person is drawn.
///
/// The dashboard used to build its own `CircleAvatar` that only ever rendered
/// initials, so the MD's photograph appeared on the profile screen and
/// nowhere else — which reads as the app having lost it. Profile, dashboard
/// and the drawer now share this, so a photograph cannot show up in one place
/// and go missing in another.
///
/// A failed image is not an error state: on a bad connection the initials are
/// the right answer, not a broken-image icon.
class UserAvatar extends StatelessWidget {
  final String? imageUrl;
  final String? name;
  final double radius;

  /// Fill behind the initials. Defaults to a translucent white, which is what
  /// the dashboard's gradient header needs.
  final Color? backgroundColor;
  final Color foregroundColor;

  /// A hairline ring, for placing the avatar on a coloured surface.
  final Color? ringColor;

  const UserAvatar({
    super.key,
    this.imageUrl,
    this.name,
    this.radius = 24,
    this.backgroundColor,
    this.foregroundColor = Colors.white,
    this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl != null && imageUrl!.trim().isNotEmpty;

    final avatar = CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor ?? Colors.white.withValues(alpha: 0.18),
      foregroundImage: hasImage ? NetworkImage(imageUrl!) : null,

      // Runs when the photograph cannot be fetched. Swallowed on purpose: the
      // initials underneath are already the fallback, and a red error box on
      // somebody's dashboard because their phone lost signal is worse than a
      // pair of letters.
      onForegroundImageError: hasImage ? (_, _) {} : null,

      child: Text(
        initialsOf(name),
        style: TextStyle(
          color: foregroundColor,
          fontSize: radius * 0.66,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );

    if (ringColor == null) return avatar;

    return Container(
      padding: const EdgeInsets.all(2.5),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: ringColor!, width: 1.5),
      ),
      child: avatar,
    );
  }
}

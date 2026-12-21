// The Settings pop-up: sound, language and the privacy policy.
import 'package:flutter/material.dart';

import 'lang.dart';
import 'privacy.dart';
import 'sounds.dart';
import 'ui.dart';

/// [onChanged] lets the screen underneath redraw in the new language.
Future<void> showSettings(BuildContext context, VoidCallback onChanged) {
  return showPopup<void>(
    context,
    StatefulBuilder(
      builder: (context, setState) {
        Widget button(
          String key,
          Color color,
          IconData icon,
          String text,
          VoidCallback onTap,
        ) => SizedBox(
          width: 220,
          child: GameButton(
            key: Key(key),
            color: color,
            onTap: onTap,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              spacing: 8,
              children: [
                Icon(icon),
                Flexible(
                  child: Text(text, style: const TextStyle(fontSize: 17)),
                ),
              ],
            ),
          ),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            OutlinedText(tr('அமைப்புகள்', 'Settings'), size: 26),
            button(
              'sound',
              const Color(0xFF9B5DE5),
              Sounds.muted ? Icons.volume_off : Icons.volume_up,
              Sounds.muted
                  ? tr('ஒலி: நிறுத்தம்', 'Sound: off')
                  : tr('ஒலி: இயக்கம்', 'Sound: on'),
              () async {
                await Sounds.toggle();
                setState(() {});
              },
            ),
            // Shows the language you would switch to.
            button(
              'language',
              const Color(0xFF22B573),
              Icons.language,
              Lang.english ? 'தமிழ்' : 'English',
              () async {
                await Lang.toggle();
                setState(() {});
                onChanged();
              },
            ),
            button(
              'privacy',
              const Color(0xFF5563DE),
              Icons.privacy_tip,
              tr('தனியுரிமை', 'Privacy'),
              () => showPrivacyPolicy(context),
            ),
            button(
              'settings_close',
              const Color(0xFFFF8A00),
              Icons.check_rounded,
              tr('மூடு', 'Close'),
              () => Navigator.of(context).pop(),
            ),
          ],
        );
      },
    ),
  );
}

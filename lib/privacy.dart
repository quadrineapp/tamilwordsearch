// The privacy policy, shown inside the game so that it works offline.
// Keep in step with store/privacy-policy.html, which is published online.
import 'package:flutter/material.dart';

import 'app_opens.dart';
import 'colors.dart';
import 'lang.dart';
import 'ui.dart';

Future<void> showPrivacyPolicy(BuildContext context) {
  return showPopup<void>(
    context,
    Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          OutlinedText(tr('தனியுரிமைக் கொள்கை', 'Privacy Policy'), size: 22),
          Text(
            tr(
              'குவாட்ரின் (Quadrine) வெளியிடும் தமிழ் சொல் தேடல், செயலி எத்தனை '
                  'முறை திறக்கப்படுகிறது என்று கணக்கிடுகிறது. திறக்கும்போது, இந்தச் '
                  'சாதனத்தில் உருவாக்கப்பட்ட ஒரு சீரற்ற அடையாள எண், இயங்குதளம், '
                  'செயலியின் பதிப்பு, திறந்த எண்ணிக்கை ஆகியவை எங்கள் சேவையகத்திற்கு '
                  'அனுப்பப்படுகின்றன. பெயர், மின்னஞ்சல், இருப்பிடம் எதுவும் '
                  'கேட்கப்படுவதில்லை. எந்த இணையதளத்தையும் போலவே, சேவையகம் உங்கள் IP '
                  'முகவரியைப் பெறுகிறது; அதை இந்தக் கணக்குடன் சேமிப்பதில்லை.\n\n'
                  'இவற்றை யாருக்கும் விற்பதோ பகிர்வதோ இல்லை. விளம்பரங்கள் இல்லை. '
                  'முன்னேற்றம், புள்ளிகள், அமைப்புகள் உங்கள் சாதனத்திலேயே இருக்கும். '
                  'உங்கள் பதிவை நீக்க, கீழே உள்ள அடையாள எண்ணுடன் எங்களுக்கு '
                  'மின்னஞ்சல் அனுப்புங்கள்.',
              'Tamil Word Search, published by Quadrine, counts how often the '
                  'app is opened. When it opens, it sends our server a random ID '
                  'made on this device, the operating system, the app version '
                  'and the number of opens. It does not ask for your name, email '
                  'or location. As with any website, the server receives your IP '
                  'address; we do not store it with the count.\n\n'
                  'We do not sell or share this information, and there are no '
                  'ads. Your progress, scores and settings stay on your device. '
                  'To have your record deleted, email us the ID shown below.',
            ),
            style: const TextStyle(color: kInk, fontSize: 14, height: 1.5),
          ),
          FutureBuilder(
            future: deviceId(),
            builder: (context, id) => SelectableText(
              'ID: ${id.data ?? ''}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kInk, fontSize: 12),
            ),
          ),
          SelectableText(
            '${tr('கேள்விகள்', 'Questions')}: quadrinecorporation@gmail.com\n'
            '${tr('நடைமுறைக்கு வரும் நாள்', 'Effective date')}: 20-12-2026',
            textAlign: TextAlign.center,
            style: const TextStyle(color: kInk, fontSize: 12, height: 1.5),
          ),
          GameButton(
            key: const Key('privacy_close'),
            color: const Color(0xFF22B573),
            onTap: () => Navigator.of(context).pop(),
            child: Text(tr('மூடு', 'Close')),
          ),
        ],
      ),
    ),
  );
}

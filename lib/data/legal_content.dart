import '../models/legal_section.dart';

const List<LegalSection> termsSections = <LegalSection>[
  LegalSection(
    heading: 'Acceptance of Terms',
    paragraphs: <String>[
      'These Terms and Conditions govern your access to and use of NutriTrack, including the mobile experience, account features, meal logging tools, and progress insights. By creating an account, browsing the app, or storing personal information in the service, you confirm that you have read and accepted these terms.',
      'If you use NutriTrack on behalf of a household, team, or other organization, you represent that you are authorized to accept these terms for that group. If you do not agree with the terms, you should stop using the app and discontinue any synchronization of personal data.',
    ],
  ),
  LegalSection(
    heading: 'Use of the App',
    paragraphs: <String>[
      'NutriTrack is intended to help users record meals, review calorie and macro targets, and monitor trends over time. The app may present estimates, visual summaries, and generated insights designed to support everyday decision making around food and routine tracking.',
      'You agree to use the app only for lawful purposes and in a manner that does not interfere with the normal operation of the service. You may not attempt to bypass security controls, reverse engineer server-side features, or misuse nutritional analysis features in a way that could degrade service availability for other users.',
    ],
  ),
  LegalSection(
    heading: 'User Responsibilities',
    paragraphs: <String>[
      'You are responsible for the accuracy of the information you enter into NutriTrack, including profile details, meal descriptions, body metrics, and any uploaded images. Nutritional summaries are only as reliable as the underlying information and the quality of the source material provided.',
      'You are also responsible for maintaining access to your device, keeping your credentials confidential, and promptly updating any information that becomes inaccurate. If you believe your account has been accessed without authorization, you should take immediate steps to secure it and contact support.',
    ],
  ),
  LegalSection(
    heading: 'Nutrition Disclaimer',
    paragraphs: <String>[
      'NutriTrack is a general wellness tool and does not provide medical, diagnostic, or treatment advice. Any calorie targets, macro suggestions, weight projections, or food analysis results are informational only and should not be treated as a substitute for guidance from a qualified clinician, dietitian, or other licensed professional.',
      'Users with medical conditions, allergies, eating disorders, pregnancy-related nutrition needs, or medication-related dietary restrictions should consult an appropriate professional before relying on any recommendation or estimate presented in the app.',
    ],
  ),
  LegalSection(
    heading: 'Account and Security',
    paragraphs: <String>[
      'When account features are enabled, you agree to provide current and accurate registration information and to keep your password secure. You remain responsible for all activity that occurs through your account unless you notify us of a verified security issue.',
      'We may require reasonable identity or ownership verification before assisting with account recovery, deletion requests, or access-related support. Security features may change over time as we improve the app and adapt to evolving technical or regulatory requirements.',
    ],
  ),
  LegalSection(
    heading: 'Termination',
    paragraphs: <String>[
      'You may stop using NutriTrack at any time. We may suspend or terminate access if we believe you have violated these terms, misused the service, attempted to compromise platform integrity, or created material risk to other users or to the service itself.',
      'Termination does not waive any rights or obligations that accrued before the termination date, including payment obligations, intellectual property protections, or limitations of liability contained in these terms.',
    ],
  ),
  LegalSection(
    heading: 'Limitation of Liability',
    paragraphs: <String>[
      'To the maximum extent permitted by applicable law, NutriTrack and its operators are not liable for indirect, incidental, special, consequential, or punitive damages arising from your use of the app, your inability to access the service, or your reliance on meal analysis, tracking summaries, or generated insights.',
      'You acknowledge that no nutrition tracking service can guarantee uninterrupted availability, perfect analytical accuracy, or a specific health outcome. Your use of the app is at your own discretion and risk.',
    ],
  ),
  LegalSection(
    heading: 'Contact Information',
    paragraphs: <String>[
      'Questions about these Terms and Conditions, compliance notices, or account-related legal requests may be directed to support@nutritrack.app. Please include enough detail for us to identify your account and understand the nature of your request.',
      'We may update these terms periodically to reflect product changes, operational needs, or legal requirements. When changes are material, we may revise the effective presentation in the app or provide an additional in-product notice.',
    ],
  ),
];

const List<LegalSection> privacySections = <LegalSection>[
  LegalSection(
    heading: 'Information We Collect',
    paragraphs: <String>[
      'NutriTrack may collect information you provide directly, such as profile details, meal entries, body measurements, progress history, support messages, and uploaded food photos. The app may also generate derived nutrition summaries and trend calculations based on the information you choose to store.',
      'Depending on your configuration, we may also collect limited technical information required to operate the service, such as authentication status, device-level storage identifiers, and request metadata used for security, diagnostics, and reliability.',
    ],
  ),
  LegalSection(
    heading: 'How We Use Information',
    paragraphs: <String>[
      'We use collected information to operate the app, personalize targets, sync account state, improve reliability, support user-requested features, and provide meal analysis results. We may also use aggregated or de-identified information to understand usage patterns and improve the product experience.',
      'We do not use your personal nutrition data to provide advertising to you inside the app. Operational use is limited to legitimate product, support, safety, and compliance purposes.',
    ],
  ),
  LegalSection(
    heading: 'Health and Nutrition Data',
    paragraphs: <String>[
      'Meal logs, calorie totals, macro breakdowns, weight history, and similar wellness information may be considered sensitive in some contexts. We treat this information with increased care and only process it to deliver features you intentionally use, such as progress tracking, journaling, and personalized summaries.',
      'You control what nutrition and body data you enter. If you prefer not to store certain categories of information, you can avoid entering them or remove them from the app where deletion tools are available.',
    ],
  ),
  LegalSection(
    heading: 'Data Storage',
    paragraphs: <String>[
      'NutriTrack stores certain information locally on your device to preserve your experience, support quick loading, and maintain your meal journal and progress history. When account sync features are enabled, selected app state may also be transmitted to our backend so it can be restored across sessions.',
      'We apply reasonable administrative and technical safeguards, but no method of storage or transmission is completely secure. You should use strong credentials and keep your device software updated.',
    ],
  ),
  LegalSection(
    heading: 'Third-Party Services',
    paragraphs: <String>[
      'Some features may rely on third-party service providers, such as image analysis partners, secure infrastructure providers, analytics tooling, or authentication support services. Those providers are only given the minimum data reasonably necessary to perform the requested function.',
      'Third-party services operate under their own terms and privacy practices. We recommend reviewing those materials when a feature depends on an external provider.',
    ],
  ),
  LegalSection(
    heading: 'Cookies and Analytics',
    paragraphs: <String>[
      'Where relevant, we may use lightweight analytics, session indicators, or similar technologies to understand app stability, feature usage, and reliability. These tools are intended to improve the product experience and are not designed to expose your meal history publicly.',
      'You may be able to limit certain analytics or storage behaviors through device settings, platform permissions, or future controls that we provide inside the app.',
    ],
  ),
  LegalSection(
    heading: 'User Rights',
    paragraphs: <String>[
      'Depending on your location, you may have rights to access, correct, export, restrict, or delete certain personal information we process. We will evaluate and respond to verified requests in accordance with applicable law and the technical capabilities of the service at the time of the request.',
      'If you would like to exercise a privacy right, contact support@nutritrack.app and include enough detail for us to understand the request and verify ownership of the account where necessary.',
    ],
  ),
  LegalSection(
    heading: 'Data Retention',
    paragraphs: <String>[
      'We retain information only for as long as reasonably necessary to provide the service, maintain account integrity, comply with law, resolve disputes, and enforce platform protections. Retention periods may vary depending on the type of information and whether the data is stored only locally or also synced to backend systems.',
      'When data is no longer required for legitimate operational or legal purposes, we aim to delete it or de-identify it using reasonable procedures appropriate for the type of information involved.',
    ],
  ),
  LegalSection(
    heading: 'Contact Us',
    paragraphs: <String>[
      'Questions, requests, or concerns about this Privacy Policy can be sent to support@nutritrack.app. Include the email associated with your account, the region you are contacting us from, and a concise description of the issue so we can respond efficiently.',
      'We may revise this policy from time to time to reflect product updates, service providers, or regulatory changes. Updated versions will be presented in the app with an updated effective presentation where appropriate.',
    ],
  ),
];

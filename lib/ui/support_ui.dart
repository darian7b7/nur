// Help and contact: the website, and an email to support with the app's version in it.

import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import 'theme.dart';
import 'words.dart';

const _site = 'darianapps.de';
const _siteUrl = 'https://darianapps.de/nur';
const _supportEmail = 'support@darianapps.de';

class SupportSection extends StatelessWidget {
  const SupportSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return SheetCard(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.helpNote, style: TextStyle(color: creamMuted, height: 1.4)),
            const SizedBox(height: 14),
            _LinkRow(
              icon: Icons.language_rounded,
              title: l.visitWebsite,
              detail: _site,
              onTap: () => openLink(context, Uri.parse(_siteUrl), _site),
            ),
            _LinkRow(icon: Icons.mail_outline_rounded, title: l.contactSupport, detail: _supportEmail, onTap: () => _email(context)),
          ],
        ),
      ),
    );
  }
}

Future<void> _email(BuildContext context) async {
  final info = await PackageInfo.fromPlatform();
  final version = '${info.version}+${info.buildNumber}';
  final query = {
    'subject': 'Nūr Support · v$version',
    'body': '\n\n\n— — —\nNūr $version',
  }.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&');
  if (context.mounted) await openLink(context, Uri(scheme: 'mailto', path: _supportEmail, query: query), _supportEmail);
}

/// Opens [uri] in its app; if none can, says it couldn't open [name].
Future<void> openLink(BuildContext context, Uri uri, String name) async {
  final messenger = ScaffoldMessenger.of(context);
  final failed = context.l.couldNotOpen(name);
  var ok = false;
  try {
    ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.title, required this.detail, required this.onTap});

  final IconData icon;
  final String title;
  final String detail;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const muted = creamMuted;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(2, 10, 2, 10),
        child: Row(
          children: [
            Icon(icon, size: 20, color: gold),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(color: cream, fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  Text(detail, style: TextStyle(color: muted, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.open_in_new_rounded, size: 16, color: muted),
          ],
        ),
      ),
    );
  }
}

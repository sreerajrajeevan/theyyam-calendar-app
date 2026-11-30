import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../app_state.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../photos.dart';
import '../services/actions.dart';
import '../services/ads.dart';
import '../theme.dart';
import '../widgets/common.dart';

const _privacyPolicyUrl = String.fromEnvironment(
  'TC_PRIVACY_POLICY_URL',
  defaultValue: '$siteBase/privacy-policy.html',
);

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static void open(BuildContext context) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final s = app.s;
    final fetched = app.data?.fetchedAt;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: TC.bg,
        surfaceTintColor: Colors.transparent,
        title: Text(s.language, style: displayFont(app.lang, size: 22)),
      ),
      body: Column(children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Center(child: AppLogo(size: 120)),
              const SizedBox(height: 18),
              for (var i = 0; i < Lang.values.length; i++)
                _LangTile(lang: Lang.values[i], selected: app.lang == Lang.values[i], onTap: () => app.setLang(Lang.values[i]))
                    .animate()
                    .fadeIn(delay: (60 * i).ms)
                    .slideX(begin: 0.08, end: 0),
              const SizedBox(height: 18),
              _Link(icon: Icons.sync_rounded, label: s.refresh, onTap: () async {
                await app.refresh();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(app.sync == SyncState.offline ? s.offline : s.updated)));
                }
              }),
              _Link(
                icon: Icons.policy_outlined,
                label: s.privacyPolicy,
                onTap: () => openUrl(_privacyPolicyUrl),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: CalendarAds.privacyOptionsRequired,
                builder: (context, isRequired, _) {
                  if (!isRequired) return const SizedBox.shrink();
                  return _Link(
                    icon: Icons.privacy_tip_outlined,
                    label: s.privacyOptions,
                    onTap: CalendarAds.showPrivacyOptions,
                  );
                },
              ),
              _Link(icon: Icons.public_rounded, label: s.website, onTap: () => openUrl(siteBase)),
              _Link(
                icon: Icons.groups_rounded,
                label: s.community,
                onTap: () => openUrl('https://chat.whatsapp.com/EZtQFGebQVrFyOR738EDMZ'),
              ),
              const SizedBox(height: 14),
              Text(s.dataCredit, textAlign: TextAlign.center, style: const TextStyle(color: TC.muted, fontSize: 12)),
              const SizedBox(height: 18),
              Text(s.photoCredits, style: displayFont(app.lang, size: 18)),
              const SizedBox(height: 4),
              Text(s.photoCreditsHint, style: const TextStyle(color: TC.muted, fontSize: 12)),
              const SizedBox(height: 8),
              for (final e in PhotoLibrary.instance.credits.entries)
                InkWell(
                  onTap: () => openUrl(e.value.source),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image(image: PhotoLibrary.instance.image(e.key), width: 44, height: 44, fit: BoxFit.cover),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(e.value.line, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5)),
                      ),
                      const Icon(Icons.open_in_new_rounded, size: 16, color: TC.muted),
                    ]),
                  ),
                ),
              if (fetched != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('${s.updated}: ${s.date(fetched)} ${fetched.hour.toString().padLeft(2, '0')}:${fetched.minute.toString().padLeft(2, '0')}',
                      textAlign: TextAlign.center, style: const TextStyle(color: TC.muted, fontSize: 11)),
                ),
            ],
          ),
        ),
      ]),
    );
  }
}

class _LangTile extends StatelessWidget {
  final Lang lang;
  final bool selected;
  final VoidCallback onTap;
  const _LangTile({required this.lang, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: selected ? TC.red.withValues(alpha: 0.12) : TC.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? TC.red : TC.line, width: selected ? 1.6 : 1),
          ),
          child: Row(children: [
            Expanded(
              child: Text(lang == Lang.en ? lang.nativeName : '${lang.nativeName} (${lang.englishName})',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: selected ? TC.red : TC.muted, width: 2),
              ),
              child: Center(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: selected ? 11 : 0,
                  height: selected ? 11 : 0,
                  decoration: const BoxDecoration(color: TC.red, shape: BoxShape.circle),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Link extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _Link({required this.icon, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: TC.red),
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded, color: TC.muted),
      );
}

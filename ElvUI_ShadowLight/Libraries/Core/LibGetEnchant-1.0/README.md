# LibGetEnchant — Shadow & Light private fork

Original library author: Xelectra. Maintained dataset additions: Repooc.
Source: Repooc/ReforgedArmory commit eb7194d02fbd662ec9543cac4f920df74114e29b,
ReforgedArmory/Libs/LibGetEnchant-1.0. The full original dataset is retained.

The project owner/author explicitly authorized this bundled copy and clarified
MIT licensing on 2026-12-12. This fork's LICENSE and X-License agree. The source
copy had conflicting BSD TOC/GPLv3 adjacent metadata; that reference repository
is unchanged. No license is inferred from its old TOC alone.

Changes: private major LibGetEnchant-1.0-ShadowLight, fork minor1, attribution,
and a same-version database-load guard to avoid older database writes when a
higher private-major minor is already registered. No embedded LibStub copy;
required ElvUI supplies it. No event frames, timers, native queries or scans.

These are English ID labels, not localized tooltip extraction, an eligibility
catalog, a list of available recipes or a complete current Retail enchant set.
A missing ID remains unknown. Current localized native tooltip text retains
priority in the armory adapter.

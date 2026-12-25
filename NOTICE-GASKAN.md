# GASKAN — notice

GASKAN is a rebranded fork of **Concat**, the open-source video editor by
Jareer Abdullah and contributors: <https://github.com/jub0t/Concat>

- This source tree is Concat **v0.2.14** (tag `v0.2.14`, commit
  `ef21b1520bb72fd49f6db26191f80784f0ab491f`) with the product renamed to
  **GASKAN**: application/window name, icon, executable (`gaskan.exe`),
  Windows version metadata, installer names and shortcuts, in-app strings
  in all 27 locales, and the MCP/API display names.
- **This is not an official Concat build**, and it is not endorsed by the
  Concat project. Upstream's trademark policy asks modified builds to ship
  under their own name and icon; GASKAN is that name, with its own icon.
- Licence: **AGPL-3.0-or-later**, unchanged. See `LICENSE`. Third-party
  notices are in `THIRD_PARTY_NOTICES.md`, also unchanged. Copyright
  notices in the source are retained. If you distribute GASKAN, you must
  offer its complete corresponding source under the same licence — this
  tree is that source.
- The in-app updater is deliberately **manual** in GASKAN: it never
  downloads an upstream Concat release over a GASKAN install. A newer
  GASKAN is installed by running a newer GASKAN installer built from this
  source (see `.github/workflows/build-gaskan-windows.yml`).
- Compatibility identifiers are deliberately **kept** from upstream so
  existing work keeps working:
  - project folders and their `concat.json` / `concat.earlier.json` files
    (a project made in Concat opens in GASKAN and vice versa);
  - the per-user data/config folder `app.concat.editor` (settings and
    downloaded AI models are reused, not downloaded again);
  - internal crate names (`concat-*`), effect/caption/text preset ids
    (`concat.classic`, …), the MCP tool id `concat_version`, the API
    schema id, and `CONCAT_*` environment variables.
- Links inside the app to the upstream site/repository (guides, the
  "Concat Hub" card, model downloads) still point upstream, as
  attribution and because the models are hosted there.

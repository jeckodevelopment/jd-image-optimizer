# JD Image Optimizer

JD Image Optimizer converts new JPEG and PNG uploads from Joomla Media Manager’s local Images adapter into WebP when the converted file is smaller. Joomla returns the new filename, and Media Manager displays the size savings or the reason the original format was retained.

## Install the preview

1. Download the `joomla-preview` artifact from a successful GitHub Actions run and extract its outer archive.
2. In Joomla 6, install `pkg_jd_imageoptimizer-0.1.0.zip` via **System → Install → Extensions**.
3. Enable **Media Action – JD Image Optimizer** in **Plugins**. The system companion is enabled on first installation.
4. In Media settings, allow the input formats and WebP in the relevant extension and MIME lists.

Use PHP 8.3 or later with GD WebP support, and EXIF for JPEG orientation. Joomla checks the published update feed and offers package updates from GitHub Releases. Remove the package through Joomla’s extension manager to uninstall both plugins.

## Conversion rules

- Defaults are WebP quality 90 and a maximum long edge of 1920 px, without upscaling. The plugin options let you select formats, quality, size and excluded folders. The default exclusions are `images/logos` and `images/branding`, including descendants.
- Conversion accepts images up to 20 MiB, 12 megapixels and 10,000 pixels per axis. It preserves PNG transparency and respects JPEG EXIF orientation. GD strips metadata and ICC profiles.
- Existing files, explicit overwrites, remote adapters, animated PNGs and other formats follow Joomla’s normal upload handling. A successful conversion stores only the WebP under a readable stem with a random suffix.
- The Joomla log `jd-image-optimizer.php` records conversion outcomes without filenames.

## Build and test

Run `python3 tools/package.py` to build the installable ZIP in `dist/`. Run `php tests/image-optimizer.php` with GD and EXIF to test the encoder. CI exercises installation, reinstallation, removal and authenticated Media Manager uploads on a disposable Joomla installation.

## License

Copyright holders and original author attribution are retained. The plugin manifests credit Jecko Development and retain the original GPL-2.0-or-later notices. This package is distributed under GPL version 3, included in [LICENSE](LICENSE).

"""Build the Joomla preview ZIP and check its manifest references."""
from io import BytesIO
import hashlib
from pathlib import Path
from xml.etree import ElementTree as ET
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[1]
manifest = ROOT / "pkg_jd_imageoptimizer.xml"
package = ET.parse(manifest).getroot()
version = package.findtext("version")
dist = ROOT / "dist"
dist.mkdir(exist_ok=True)
output = dist / f"{manifest.stem}-{version}.zip"

with ZipFile(output, "w", ZIP_DEFLATED) as archive:
    archive.write(manifest, manifest.name)
    archive.write(ROOT / "LICENSE", "LICENSE")
    for child in package.findall("files/file"):
        filename = child.text.strip()
        plugin = ROOT / Path(filename).stem
        element = child.attrib["id"]
        plugin_manifest = plugin / f"{element}.xml"
        definition = ET.parse(plugin_manifest).getroot()
        assert definition.attrib["type"] == child.attrib["type"], plugin_manifest
        assert definition.attrib["group"] == child.attrib["group"], plugin_manifest
        assert definition.findtext("version") == version, plugin_manifest
        assert definition.find("files/*[@plugin]").attrib["plugin"] == element, plugin_manifest

        paths = {plugin_manifest}
        for entry in definition.findall("files/*") + definition.findall("languages/language"):
            paths.add(plugin / entry.text.strip())
        for media in definition.findall("media"):
            for entry in media:
                paths.add(plugin / media.attrib["folder"] / entry.text.strip())

        data = BytesIO()
        with ZipFile(data, "w", ZIP_DEFLATED) as plugin_zip:
            for path in sorted(paths):
                if path.is_dir():
                    for file in sorted(path.rglob("*")):
                        if file.is_file():
                            plugin_zip.write(file, file.relative_to(plugin))
                else:
                    plugin_zip.write(path, path.relative_to(plugin))
        archive.writestr(f'{package.find("files").attrib["folder"]}/{filename}', data.getvalue())

update = ET.Element("updates")
entry = ET.SubElement(update, "update")
for key, value in {
    "name": "JD Image Optimizer",
    "description": "JD Image Optimizer for Joomla",
    "element": "pkg_jd_imageoptimizer",
    "type": "package",
    "client": "site",
    "version": version,
    "infourl": "https://github.com/jeckodevelopment/jd-image-optimizer",
    "downloads": "",
}.items():
    if key != "downloads":
        ET.SubElement(entry, key).text = value
downloads = ET.SubElement(entry, "downloads")
url = ET.SubElement(downloads, "downloadurl", {"type": "full", "format": "zip"})
url.text = f"https://github.com/jeckodevelopment/jd-image-optimizer/releases/download/v{version}/{output.name}"
ET.SubElement(entry, "targetplatform", {"name": "joomla", "version": "6\\.*"})
ET.SubElement(entry, "php_minimum").text = "8.3.0"
ET.SubElement(entry, "sha256").text = hashlib.sha256(output.read_bytes()).hexdigest()
ET.indent(update)
ET.ElementTree(update).write(ROOT / "updates.xml", encoding="utf-8", xml_declaration=True)
print(output)

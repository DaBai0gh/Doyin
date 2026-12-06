#!/usr/bin/env python3
"""Source/asset checks; does not replace Flutter tests or Android verification."""
import hashlib
import json
import re
from pathlib import Path
from xml.etree import ElementTree as ET

ROOT = Path(__file__).resolve().parents[1]
icons = ROOT / 'assets/icons'
source = (ROOT / 'lib/widgets/app_icon.dart').read_text()
aliases = dict(re.findall(r"static const (\w+) = '([^']+)';", source))
used = set()
for path in (ROOT / 'lib').rglob('*.dart'):
    text = path.read_text()
    used.update(re.findall(r'AppIcons\.(\w+)', text))
    # 允许个别地方用 Material 字形（例如暂停按钮的圆角三角），其余必须走 AppIcon
    allowed = {'video_card.dart'}
    if path.name not in allowed:
        assert not re.search(r'\bIcons\.|\bIcon\(', text), path
assert not used.difference(aliases), sorted(used.difference(aliases))
for name in aliases.values():
    assert (icons / f'{name}.svg').is_file(), name
svgs = list(icons.glob('*.svg'))
for path in svgs:
    root = ET.parse(path).getroot()
    assert root.tag.endswith('svg'), path
    assert root.attrib['viewBox'] == '0 0 24 24', path
manifest = ET.parse(ROOT / 'android/app/src/main/AndroidManifest.xml').getroot()
ns = '{http://schemas.android.com/apk/res/android}'
application = manifest.find('application')
assert application.attrib[ns + 'label'] == 'Traces'
assert application.attrib[ns + 'icon'] == '@mipmap/ic_launcher'
assert 'const WebEngineHost()' in (ROOT / 'lib/features/shell/main_shell.dart').read_text()
assert 'BoxFit.cover' in (ROOT / 'lib/features/feed/video_card.dart').read_text()
assert 'NavigationMetrics.barHeight(context)' in (ROOT / 'lib/features/feed/video_card.dart').read_text()
assert 'canResume' in (ROOT / 'lib/features/feed/widgets/play_progress.dart').read_text()
assert 'assets/icons/' in (ROOT / 'pubspec.yaml').read_text()
print(json.dumps({'status': 'passed', 'aliases': len(aliases), 'used_aliases': len(used),
    'svg_count': len(svgs), 'svg_bytes': sum(p.stat().st_size for p in svgs),
    'scope': 'source and bundled assets, not device runtime'}, ensure_ascii=False, indent=2))

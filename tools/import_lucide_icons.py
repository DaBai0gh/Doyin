import json, pathlib, re, os, concurrent.futures, urllib.request, xml.etree.ElementTree as ET, hashlib
ROOT=pathlib.Path('/root/workspace/douying')
MAP={
'add':'plus','add_rounded':'plus','alternate_email':'at-sign','arrow_back_ios_new':'chevron-left',
'cable':'cable','campaign_outlined':'megaphone','chat_bubble_outline':'message-circle','chat_bubble_outline_rounded':'message-circle','chat_bubble_rounded':'message-circle',
'check':'check','chevron_right':'chevron-right','circle':'circle','close':'x','code':'code','construction_outlined':'construction',
'copy':'copy','content_copy':'copy','delete_outline':'trash-2','dns_outlined':'server','download_outlined':'download',
'edit_note':'notebook-pen','edit_outlined':'pencil','favorite':'heart','favorite_border':'heart','favorite_border_rounded':'heart','favorite_rounded':'heart',
'flag_outlined':'flag','graphic_eq':'audio-lines','history':'history','inbox_outlined':'inbox','info_outline':'info','ios_share':'share',
'link':'link','live_tv_outlined':'tv','local_fire_department':'flame','location_on_outlined':'map-pin','lock_outline':'lock','login_rounded':'log-in',
'menu':'menu','mode_comment':'message-circle','mode_comment_outlined':'message-circle','mode_comment_rounded':'message-circle','monitor_heart_outlined':'activity','more_horiz':'ellipsis','movie_outlined':'clapperboard',
'music_note':'music-2','notifications_none':'bell','open_in_new':'external-link','palette_outlined':'palette','people_outline':'users','person':'user-round',
'person_add':'user-round-plus','person_add_alt':'user-round-plus','person_add_alt_1_rounded':'user-round-plus','person_off_outlined':'user-round-x','person_outline':'user-round',
'photo_library_outlined':'images','play_arrow':'play','play_arrow_rounded':'play','qr_code_2':'qr-code','refresh':'rotate-cw','remove_red_eye':'eye','reply_rounded':'forward',
'search':'search','send':'send','settings_outlined':'settings','speed':'gauge','star_border':'star','star_border_rounded':'star','star_rounded':'star',
 'thumb_down_alt_outlined':'thumbs-down','videocam_off_outlined':'video-off','videocam_outlined':'video','wifi_off':'wifi-off',
 'pause':'pause','volume_2':'volume-2','volume_up':'volume-2','volume_off':'volume-x','copy':'copy','external_link':'external-link','music':'music-2','share':'forward',
 'settings':'settings','notifications':'bell','groups':'users','person_add_alt_1':'user-round-plus','bookmark':'bookmark','bookmark_border':'bookmark','logout':'log-out','headphones':'headphones','check_circle_outline':'circle-check','arrow_forward':'arrow-right','arrow_back':'arrow-left','mail_outline':'mail','chat_bubble':'message-circle','star':'star',
}
EXCLUDE={'lib/features/feed/feed_page.dart','lib/features/feed/video_card.dart','lib/features/feed/widgets/play_progress.dart','lib/features/shell/main_shell.dart','lib/features/messages/messages_page.dart','lib/features/profile/me_page.dart','lib/widgets/login_pages.dart','lib/features/search/video_detail_page.dart','lib/widgets/douyin_icon.dart'}
icons=ROOT/'assets/icons'; icons.mkdir(parents=True, exist_ok=True)
base='https://cdn.jsdelivr.net/npm/lucide-static@0.468.0/icons/'
def download(name):
 url=base+name+'.svg'
 req=urllib.request.Request(url,headers={'User-Agent':'Traces-icon-import/1.0'})
 with urllib.request.urlopen(req,timeout=90) as r: data=r.read()
 doc=ET.fromstring(data); assert doc.tag.endswith('svg') and doc.get('viewBox')=='0 0 24 24',name
 (icons/(name+'.svg')).write_bytes(data)
 return name,len(data),hashlib.sha256(data).hexdigest(),url
with concurrent.futures.ThreadPoolExecutor(max_workers=8) as executor:
 rows=list(executor.map(download,sorted(set(MAP.values()))))
for name in ['heart','star','play','circle']:
 source=(icons/(name+'.svg')).read_text()
 assert 'fill="none"' in source
 (icons/(name+'-filled.svg')).write_text(source.replace('fill="none"','fill="currentColor"',1))
(ROOT/'assets/icons/sources.json').write_text(json.dumps({'package':'lucide-static','version':'0.468.0','source':'https://github.com/lucide-icons/lucide','icons':[{'name':n,'bytes':s,'sha256':h,'url':u} for n,s,h,u in rows],'variants':'*-filled.svg: original upstream geometry, root fill=currentColor only'},indent=2)+'\n')
for p in sorted((ROOT/'lib').rglob('*.dart')):
 rel=p.relative_to(ROOT).as_posix()
 if rel in EXCLUDE: continue
 text=p.read_text()
 if not re.search(r'\bIcons\.|\bIconData\b|\bIcon\s*\(',text): continue
 names=set(re.findall(r'\bIcons\.([\w]+)',text)); missing=names-MAP.keys()
 if missing: raise RuntimeError(f'{rel}: unmapped {missing}')
 text=re.sub(r'\bIcons\.', 'AppIcons.', text)
 text=re.sub(r'\bIconData\b','String',text)
 text=re.sub(r'\bIcon\s*\(','AppIcon(',text)
 import_path=os.path.relpath(ROOT/'lib/widgets/app_icon.dart',p.parent)
 if "import '"+import_path+"';" not in text:
  text="import '"+import_path+"';\n"+text
 p.write_text(text)
print('downloaded',len(rows),'official SVG icons; migrated non-parent files')
(ROOT/'tools/icon-map.json').write_text(json.dumps(MAP,indent=2)+'\n')

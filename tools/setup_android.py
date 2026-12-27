#!/usr/bin/env python3
"""Creates android/build from Godot's template and adds the game's Google services.

    python3 tools/setup_android.py path/to/android_source.zip

android_source.zip is inside the Godot 4.7.2 export templates (.tpz). Run again after
changing anything in android_plugin/. android/ is generated and is not in git.
"""
import json, pathlib, shutil, sys, zipfile
ROOT = pathlib.Path(__file__).resolve().parent.parent
PLUG, OUT = ROOT / 'android_plugin', ROOT / 'android' / 'build'
VERSION = '4.7.2.stable'

def patch(path, *pairs):
    s = path.read_text()
    for a, b in pairs:
        if s.count(a) != 1:
            sys.exit(f'{path.name}: template changed, cannot find: {a[:60]}')
        s = s.replace(a, b)
    path.write_text(s)

def main():
    src = pathlib.Path(sys.argv[1])
    if OUT.exists():
        shutil.rmtree(OUT)
    OUT.mkdir(parents=True)
    with zipfile.ZipFile(src) as z:
        z.extractall(OUT)
    (OUT / 'gradlew').chmod(0o755)
    (OUT.parent / '.build_version').write_text(VERSION + '\n')
    (OUT / '.gdignore').write_text('')
    ids = dict(l.split('=', 1) for l in (PLUG / 'ids.properties').read_text().splitlines() if '=' in l and not l.startswith('#'))
    ids = {k.strip(): v.strip() for k, v in ids.items()}
    java = OUT / 'src/main/java/com/godot/game'
    for f in (PLUG / 'src').glob('*.kt'):
        shutil.copy(f, java)
    (OUT / 'res/xml').mkdir(exist_ok=True)
    shutil.copy(PLUG / 'share_paths.xml', OUT / 'res/xml/share_paths.xml')
    games = json.dumps({k: v for k, v in ids.items() if v and k.startswith(('board_', 'ach_'))}, separators=(',', ':')).replace('"', '\\\\\\"')
    firebase = (ROOT / 'google-services.json').exists()
    if firebase:
        shutil.copy(ROOT / 'google-services.json', OUT)
    # Google's libraries are built with Kotlin 2.4; the template's 2.1 cannot read them.
    patch(OUT / 'config.gradle', ("kotlinVersion      : '2.1.21'", "kotlinVersion      : '2.3.21'"))
    patch(OUT / 'build.gradle', ('''    kotlinOptions {
        jvmTarget = versions.javaVersion
    }
''', '''    kotlin {
        compilerOptions {
            jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17
        }
    }
'''))
    plugins = "    id 'org.jetbrains.kotlin.android'\n"
    if firebase:
        plugins += "    id 'com.google.gms.google-services'\n    id 'com.google.firebase.crashlytics'\n"
    patch(OUT / 'build.gradle',
        ("    id 'org.jetbrains.kotlin.android'\n", plugins),
        ('    implementation "androidx.fragment:fragment:$versions.fragmentVersion"\n',
         '''    implementation "androidx.fragment:fragment:$versions.fragmentVersion"

    // 60 Second City: Google services
    implementation "com.google.android.libraries.ads.mobile.sdk:ads-mobile-sdk:1.7.0"
    implementation "com.google.android.ump:user-messaging-platform:4.0.0"
    implementation platform("com.google.firebase:firebase-bom:35.3.0")
    implementation "com.google.firebase:firebase-analytics"
    implementation "com.google.firebase:firebase-crashlytics"
    implementation "com.google.firebase:firebase-crashlytics-ndk"
    implementation "com.google.android.gms:play-services-games-v2:21.0.0"
'''),
        ("        missingDimensionStrategy 'products', 'template'\n",
         f'''        missingDimensionStrategy 'products', 'template'
        buildConfigField "String", "ADMOB_APP_ID", '"{ids['admob_app_id']}"'
        buildConfigField "String", "ADMOB_REWARDED", '"{ids['admob_rewarded']}"'
        buildConfigField "String", "GAMES_APP_ID", '"{ids.get('games_app_id', '')}"'
        buildConfigField "String", "GAMES_IDS", '"{games}"'
'''))
    if firebase:
        patch(OUT / 'settings.gradle', ("        id 'org.jetbrains.kotlin.android' version versions.kotlinVersion\n",
            "        id 'org.jetbrains.kotlin.android' version versions.kotlinVersion\n        id 'com.google.gms.google-services' version '4.6.0'\n        id 'com.google.firebase.crashlytics' version '3.0.8'\n"))
    meta = f'''        <meta-data android:name="org.godotengine.plugin.v2.SixtyBridge" android:value="com.godot.game.SixtyBridge" />
        <meta-data android:name="com.google.android.gms.ads.APPLICATION_ID" android:value="{ids['admob_app_id']}" />
'''
    if ids.get('games_app_id'):
        meta += f'''        <meta-data android:name="com.google.android.gms.games.APP_ID" android:value="\\u0020{ids['games_app_id']}" />\n'''
    meta += '''        <provider
            android:name=".ShareProvider"
            android:authorities="${applicationId}.share"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data android:name="android.support.FILE_PROVIDER_PATHS" android:resource="@xml/share_paths" />
        </provider>

    </application>'''
    patch(OUT / 'src/main/AndroidManifest.xml', ('    </application>', meta))
    test = '3940256099942544' in ids['admob_rewarded']
    print(f'android/build ready. Ads: {"TEST ids" if test else "live ids"}. Firebase: {"on" if firebase else "off (no google-services.json)"}. Play Games: {"on" if ids.get("games_app_id") else "off"}.')

main()

# تسليم المشروع لمحادثة جديدة

اقرأ هذا الملف أولاً، ثم `README.md` و`docs/RELEASE.md`.

## الحالة
- اللعبة مكتملة وقابلة للعب: Godot 4.7.2، أندرويد، ست لغات (ar, en, es, hi, pt, fr)، الإصدار 0.9.0.
- نجحت اختبارات الوحدة (1268 فحصاً) واختبار اللعب، وعملت نسخة سابقة على محاكي أندرويد 11.
- لم يُختبر بعد: هاتف حقيقي، الأداء على الأجهزة الضعيفة، ظهور إعلان حقيقي، تصدير المقطع على الجهاز، Firebase وPlay Games.
- لم يُنشر شيء في المتجر.

## 1. AdMob (يحتاج محادثة تتحكم في Chrome على الكمبيوتر)
لم يُنشأ شيء لهذه اللعبة بعد. المطلوب:
1. افتح `https://apps.admob.com`. إذا طُلب تسجيل الدخول فتوقف ليسجّل صاحب الحساب بنفسه.
2. Apps > Add app > Android، غير منشور في متجر، الاسم المؤقت `City Rescue`.
3. Ad unit من نوع Rewarded: الاسم `rewarded_main`، الكمية `1`، العنصر `reward`.
4. ضع App ID (فيه `~`) وAd unit ID (فيه `/`) في `android_plugin/ids.properties`.

لا توافق على شروط بدلاً من صاحب الحساب، ولا تغيّر بيانات الدفع أو الضرائب، ولا تعدّل تطبيقاته الأخرى.
نسخة التجربة تستخدم إعلانات Google الاختبارية دائماً. لا تضغط على الإعلانات الحقيقية.

## 2. اسم اللعبة (لم يُعتمد ولم يتغير في الملفات)
- صاحب المشروع وافق على تغيير "60 Second City"، وهو اسم لعبة لوحية من Buffalo Games.
- مستبعد: `Tick Town` (تطبيق أطفال على Google Play)، و`Minute Mayor` (لعبة على Steam).
- المقترح: **Hurryburg**، والبديل Wobbleburg. لم يظهر اسم مطابق في Google Play الأمريكي وSteam والويب وسجل العلامات الأمريكي بتاريخ 27 ديسمبر 2026. الفحص أولي، ولم يشمل App Store ولا الدول الأخرى.
- انتظر موافقة صاحب المشروع على الاسم ومعرّف الحزمة. المعرّف الحالي `com.tinyclock.sixtycity`، ولا يتغير بعد أول نشر.

عند الموافقة غيّر الاسم في: صف `APP` في `tools/gen_i18n.py`، و`project.godot`، و`export_presets.cfg`، و`tools/build.sh`، و`tools/gen_listing.py`، و`tools/make_icon.gd`، و`tools/make_web.py`، و`store/privacy_policy.html`، و`README.md`، و`docs/`. بعدها أعد توليد النصوص والصور والفيديو (بطاقة نهايته تحمل الاسم أيضاً)، ثم ابنِ واختبر.

## 3. البناء
- `python3 tools/setup_android.py <android_source.zip>` ثم `ANDROID_HOME=... tools/build.sh apk` أو `aab`. الملف `android_source.zip` من قوالب تصدير Godot 4.7.2.
- نسخة `aab` تحتاج مفتاح التوقيع و`keystore.properties`. هما عند صاحب المشروع في `PRIVATE-signing-key.zip`. لا ترفعهما إلى GitHub أبداً.

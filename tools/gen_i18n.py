"""Writes assets/i18n/text.csv. Columns: en | ar | es | hi | pt | fr"""
import csv,os
T='''
APP|60 Second City|مدينة الـ60 ثانية|Ciudad de 60 Segundos|60 सेकंड सिटी|Cidade de 60 Segundos|Ville en 60 Secondes
PLAY|Play|العب|Jugar|खेलें|Jogar|Jouer
LEVEL|Level %d|المستوى %d|Nivel %d|लेवल %d|Nível %d|Niveau %d
MAP|Cities|المدن|Ciudades|शहर|Cidades|Villes
BUILD|My city|مدينتي|Mi ciudad|मेरा शहर|Minha cidade|Ma ville
EVENTS|Challenges|التحديات|Retos|चुनौतियाँ|Desafios|Défis
FRIENDS|Friends|الأصدقاء|Amigos|दोस्त|Amigos|Amis
AWARDS|Awards|الإنجازات|Logros|उपलब्धियाँ|Conquistas|Trophées
SETTINGS|Settings|الإعدادات|Ajustes|सेटिंग्स|Ajustes|Réglages
CITY_0|Verdia|فيرديا|Verdia|वर्डिया|Verdia|Verdia
CITY_1|Ambara|أمبارا|Ambara|अंबारा|Ambara|Ambara
CITY_2|Nordhaven|نوردهافن|Nordhaven|नॉर्डहेवन|Nordhaven|Nordhaven
CITY_3|Neonix|نيونكس|Neonix|नियोनिक्स|Neonix|Neonix
CITY_4|Aeropolis|إيروبوليس|Aerópolis|एयरोपोलिस|Aerópolis|Aéropolis
NEED_STARS|%d stars to unlock|تُفتح بـ %d نجمة|%d estrellas para abrir|खोलने के लिए %d सितारे|%d estrelas para abrir|%d étoiles pour ouvrir
HZ_fire|Fire|حريق|Incendio|आग|Incêndio|Incendie
HZ_flood|Flood|فيضان|Inundación|बाढ़|Enchente|Inondation
HZ_meteor|Meteors|نيازك|Meteoritos|उल्कापिंड|Meteoros|Météores
HZ_sand|Sandstorm|عاصفة رملية|Tormenta de arena|रेत का तूफ़ान|Tempestade de areia|Tempête de sable
HZ_shortage|Shortage|نقص الموارد|Escasez|संसाधनों की कमी|Escassez|Pénurie
HZ_quake|Earthquake|زلزال|Terremoto|भूकंप|Terremoto|Séisme
HZ_storm|Storm|عاصفة|Tormenta|तूफ़ान|Tempestade|Orage
HZ_blackout|Blackout|انقطاع الكهرباء|Apagón|बिजली गुल|Apagão|Panne de courant
HZ_cat|Giant cat|القط العملاق|Gato gigante|विशाल बिल्ली|Gato gigante|Chat géant
HZ_gravity|Gravity glitch|خلل الجاذبية|Fallo de gravedad|गुरुत्वाकर्षण गड़बड़ी|Falha na gravidade|Bug de gravité
HOW_fire|Tap the flames to put them out before they spread.|المس اللهب لإطفائه قبل أن ينتشر.|Toca las llamas para apagarlas antes de que se extiendan.|आग फैलने से पहले लपटों पर टैप करके बुझाएँ।|Toque nas chamas para apagá-las antes que se espalhem.|Touche les flammes pour les éteindre avant qu’elles se propagent.
HOW_flood|Drag buildings to high ground. Walls hold the sea back. Tap water to pump it out.|اسحب المباني إلى الأرض المرتفعة. الجدران تصد البحر. المس الماء لضخه خارجاً.|Arrastra los edificios a zonas altas. Los muros frenan el mar. Toca el agua para bombearla.|इमारतों को ऊँची ज़मीन पर खींचें। दीवारें समुद्र को रोकती हैं। पानी निकालने के लिए उस पर टैप करें।|Arraste os prédios para o alto. Muros seguram o mar. Toque na água para bombeá-la.|Glisse les bâtiments en hauteur. Les murs retiennent la mer. Touche l’eau pour la pomper.
HOW_meteor|Red targets show the impact. Drag the building away or tap the target to blast the meteor.|الأهداف الحمراء تكشف مكان السقوط. اسحب المبنى بعيداً أو المس الهدف لتفجير النيزك.|Los blancos rojos marcan el impacto. Aparta el edificio o toca el blanco para destruir el meteorito.|लाल निशान टक्कर की जगह बताते हैं। इमारत हटाएँ या निशान पर टैप करके उल्का उड़ाएँ।|Alvos vermelhos mostram o impacto. Afaste o prédio ou toque no alvo para destruir o meteoro.|Les cibles rouges montrent l’impact. Déplace le bâtiment ou touche la cible pour détruire le météore.
HOW_sand|Walls stop the wind. Tap sand to blow it away.|الجدران توقف الرياح. المس الرمل لإزاحته.|Los muros frenan el viento. Toca la arena para soplarla.|दीवारें हवा को रोकती हैं। रेत उड़ाने के लिए उस पर टैप करें।|Muros param o vento. Toque na areia para soprá-la.|Les murs arrêtent le vent. Touche le sable pour le souffler.
HOW_shortage|Pick the supply a building asks for, then tap that building.|اختر المورد الذي يطلبه المبنى ثم المس المبنى.|Elige el recurso que pide un edificio y toca ese edificio.|इमारत जो सामान माँगे उसे चुनें, फिर उस इमारत पर टैप करें।|Escolha o recurso que o prédio pede e toque nele.|Choisis la ressource demandée, puis touche le bâtiment.
HOW_quake|Cracks show where it will hit. Tap a building to brace it, or drag it off the crack.|الشقوق تكشف موقع الهزة. المس المبنى لتدعيمه أو اسحبه بعيداً عن الشق.|Las grietas muestran dónde golpeará. Toca un edificio para reforzarlo o sácalo de la grieta.|दरारें बताती हैं झटका कहाँ लगेगा। इमारत को मज़बूत करने के लिए टैप करें या दरार से हटाएँ।|Rachaduras mostram onde vai tremer. Toque no prédio para reforçá-lo ou tire-o da rachadura.|Les fissures montrent où ça frappera. Touche un bâtiment pour le renforcer ou éloigne-le.
HOW_storm|Tap an empty tile to plant a lightning rod. Drag buildings out of the wind lanes.|المس خانة فارغة لوضع مانعة صواعق. اسحب المباني خارج مسارات الرياح.|Toca una casilla libre para poner un pararrayos. Saca los edificios del viento.|तड़ित चालक लगाने के लिए खाली टाइल पर टैप करें। इमारतों को हवा के रास्ते से हटाएँ।|Toque num espaço vazio para pôr um para-raios. Tire os prédios do vento.|Touche une case vide pour poser un paratonnerre. Sors les bâtiments du vent.
HOW_blackout|Tap roads to turn them. Link every building to the power plant.|المس الطرق لتدويرها. صِل كل مبنى بمحطة الطاقة.|Toca las calles para girarlas. Conecta cada edificio a la central.|सड़कों को घुमाने के लिए टैप करें। हर इमारत को बिजलीघर से जोड़ें।|Toque nas ruas para girá-las. Ligue cada prédio à usina.|Touche les routes pour les tourner. Relie chaque bâtiment à la centrale.
HOW_cat|She only wants to play! Tap an empty tile to throw yarn far from your buildings.|إنها تريد اللعب فقط! المس خانة فارغة لرمي كرة الصوف بعيداً عن المباني.|¡Solo quiere jugar! Toca una casilla libre para lanzar un ovillo lejos de los edificios.|वह बस खेलना चाहती है! इमारतों से दूर ऊन का गोला फेंकने के लिए खाली टाइल पर टैप करें।|Ela só quer brincar! Toque num espaço vazio para jogar um novelo longe dos prédios.|Elle veut juste jouer ! Touche une case vide pour lancer une pelote loin des bâtiments.
HOW_gravity|Floating buildings will drop. Tap them to anchor them back down.|المباني الطافية ستسقط. المسها لتثبيتها على الأرض.|Los edificios que flotan caerán. Tócalos para anclarlos.|तैरती इमारतें गिर जाएँगी। उन्हें ज़मीन पर टिकाने के लिए टैप करें।|Prédios flutuando vão cair. Toque neles para ancorá-los.|Les bâtiments qui flottent vont tomber. Touche-les pour les ancrer.
SP_fire|Water|ماء|Agua|पानी|Água|Eau
SP_flood|Pump|مضخة|Bomba|पंप|Bomba|Pompe
SP_meteor|Laser|ليزر|Láser|लेज़र|Laser|Laser
SP_sand|Blow|نفخ|Soplar|उड़ाएँ|Soprar|Souffler
SP_shortage|Supply|إمداد|Recurso|सामान|Recurso|Livrer
SP_quake|Brace|تدعيم|Reforzar|मज़बूती|Reforçar|Renforcer
SP_storm|Rod|مانعة|Pararrayos|तड़ित चालक|Para-raios|Parafoudre
SP_blackout|Turn|تدوير|Girar|घुमाएँ|Girar|Tourner
SP_cat|Yarn|صوف|Ovillo|ऊन|Novelo|Pelote
SP_gravity|Anchor|تثبيت|Anclar|टिकाएँ|Ancorar|Ancrer
WALL|Wall|جدار|Muro|दीवार|Muro|Mur
FIX|Repair|إصلاح|Reparar|मरम्मत|Reparar|Réparer
TIP_MOVE|Drag a building to move it.|اسحب المبنى لتحريكه.|Arrastra un edificio para moverlo.|इमारत को हटाने के लिए उसे खींचें।|Arraste um prédio para movê-lo.|Glisse un bâtiment pour le déplacer.
TIP_WALL|Pick Wall, then tap an empty tile.|اختر الجدار ثم المس خانة فارغة.|Elige Muro y toca una casilla libre.|दीवार चुनें, फिर खाली टाइल पर टैप करें।|Escolha Muro e toque num espaço vazio.|Choisis Mur, puis touche une case vide.
TIP_ENERGY|Every action uses energy. It refills by itself.|كل حركة تستهلك طاقة، وهي تتجدد تلقائياً.|Cada acción gasta energía. Se recarga sola.|हर काम में ऊर्जा लगती है। यह अपने आप भरती है।|Cada ação gasta energia. Ela recarrega sozinha.|Chaque action coûte de l’énergie. Elle se recharge seule.
GOT_IT|Got it|فهمت|Entendido|समझ गया|Entendi|Compris
READY|Ready|استعد|Listos|तैयार|Preparar|Prêt
GO|Save them!|أنقذهم!|¡Sálvalos!|इन्हें बचाओ!|Salve-os!|Sauve-les !
WARN_quake|Earthquake coming|زلزال قادم|Viene un terremoto|भूकंप आ रहा है|Terremoto chegando|Séisme imminent
WARN_gust|Strong wind coming|رياح قوية قادمة|Viene viento fuerte|तेज़ हवा आ रही है|Vento forte chegando|Vent violent en approche
LAST10|Last 10 seconds!|آخر 10 ثوانٍ!|¡Últimos 10 segundos!|आख़िरी 10 सेकंड!|Últimos 10 segundos!|10 dernières secondes !
PAUSED|Paused|إيقاف مؤقت|Pausa|रुका हुआ|Pausado|Pause
RESUME|Resume|متابعة|Seguir|जारी रखें|Continuar|Reprendre
RETRY|Try again|أعد المحاولة|Reintentar|फिर कोशिश करें|Tentar de novo|Réessayer
QUIT|Leave|خروج|Salir|बाहर जाएँ|Sair|Quitter
WIN|City saved!|أُنقذت المدينة!|¡Ciudad a salvo!|शहर बच गया!|Cidade salva!|Ville sauvée !
LOSE|The city fell|سقطت المدينة|La ciudad cayó|शहर गिर गया|A cidade caiu|La ville est tombée
LOSE_SUB|You held on for %d seconds.|صمدت %d ثانية.|Aguantaste %d segundos.|आप %d सेकंड टिके रहे।|Você resistiu %d segundos.|Tu as tenu %d secondes.
SCORE|Score|النتيجة|Puntos|स्कोर|Pontos|Score
BEST|Best|الأفضل|Récord|सर्वश्रेष्ठ|Recorde|Record
NEW_BEST|New best!|رقم قياسي جديد!|¡Nuevo récord!|नया रिकॉर्ड!|Novo recorde!|Nouveau record !
SAVED_PCT|%d%% of the city saved|تم إنقاذ %d%% من المدينة|%d%% de la ciudad a salvo|%d%% शहर बचाया|%d%% da cidade salva|%d%% de la ville sauvée
NEXT|Next|التالي|Siguiente|अगला|Próximo|Suivant
HOME|Home|الرئيسية|Inicio|होम|Início|Accueil
AD_DOUBLE|Double coins|ضاعف العملات|Duplicar monedas|सिक्के दोगुने करें|Dobrar moedas|Doubler les pièces
AD_REVIVE|Second chance|فرصة ثانية|Segunda oportunidad|दूसरा मौका|Segunda chance|Seconde chance
AD_REVIVE_SUB|Watch an ad and carry on from here.|شاهد إعلاناً وأكمل من هنا.|Mira un anuncio y sigue desde aquí.|विज्ञापन देखें और यहीं से जारी रखें।|Veja um anúncio e continue daqui.|Regarde une pub et reprends ici.
AD_SPEED|Finish now|أنهِ الآن|Terminar ya|अभी पूरा करें|Concluir já|Finir maintenant
AD_TOOL|Free rescue tool|أداة إنقاذ مجانية|Herramienta gratis|मुफ़्त बचाव टूल|Ferramenta grátis|Outil gratuit
AD_COINS|Free coins|عملات مجانية|Monedas gratis|मुफ़्त सिक्के|Moedas grátis|Pièces gratuites
AD_GIFT|Extra gift|هدية إضافية|Regalo extra|अतिरिक्त उपहार|Presente extra|Cadeau bonus
AD_NONE|No ad available right now. Try again later.|لا يوجد إعلان متاح الآن. حاول لاحقاً.|No hay anuncios ahora. Prueba más tarde.|अभी कोई विज्ञापन उपलब्ध नहीं है। बाद में कोशिश करें।|Nenhum anúncio agora. Tente mais tarde.|Aucune pub disponible. Réessaie plus tard.
NO_THANKS|No thanks|لا شكراً|No, gracias|नहीं, धन्यवाद|Não, obrigado|Non merci
BOOST_0|Freeze|تجميد|Congelar|फ़्रीज़|Congelar|Gel
BOOST_1|Dome|قبة|Cúpula|गुंबद|Cúpula|Dôme
BOOST_2|Heal all|إصلاح شامل|Curar todo|सब ठीक करें|Curar tudo|Tout soigner
B_home|Homes|المنازل|Casas|घर|Casas|Maisons
B_tower|Towers|الأبراج|Torres|टावर|Torres|Tours
B_hospital|Hospital|المستشفى|Hospital|अस्पताल|Hospital|Hôpital
B_plant|Power plant|محطة الطاقة|Central|बिजलीघर|Usina|Centrale
B_market|Market|السوق|Mercado|बाज़ार|Mercado|Marché
B_school|School|المدرسة|Escuela|स्कूल|Escola|École
B_station|Rescue station|مركز الإنقاذ|Estación de rescate|बचाव केंद्र|Posto de resgate|Caserne
P_home|Tougher homes|منازل أقوى|Casas más fuertes|मज़बूत घर|Casas mais fortes|Maisons plus solides
P_tower|Tougher towers|أبراج أقوى|Torres más fuertes|मज़बूत टावर|Torres mais fortes|Tours plus solides
P_hospital|Stronger repairs|إصلاح أقوى|Reparación más potente|बेहतर मरम्मत|Reparo mais forte|Réparations plus fortes
P_plant|Faster energy|طاقة أسرع|Energía más rápida|तेज़ ऊर्जा|Energia mais rápida|Énergie plus rapide
P_market|More coins|عملات أكثر|Más monedas|ज़्यादा सिक्के|Mais moedas|Plus de pièces
P_school|Bigger daily gift|هدية يومية أكبر|Mejor regalo diario|बड़ा दैनिक उपहार|Presente diário maior|Cadeau du jour plus gros
P_station|More starting energy|طاقة أكبر عند البداية|Más energía inicial|शुरू में ज़्यादा ऊर्जा|Mais energia inicial|Plus d’énergie au départ
LV|Lv %d|مستوى %d|Nv %d|लेवल %d|Nv %d|Niv %d
MAX|Max|الأقصى|Máx|अधिकतम|Máx|Max
UPGRADE|Upgrade|تطوير|Mejorar|अपग्रेड|Melhorar|Améliorer
BUILDING|Building… %s|قيد البناء… %s|Construyendo… %s|निर्माण जारी… %s|Construindo… %s|Construction… %s
NOT_ENOUGH|Not enough coins|العملات غير كافية|Faltan monedas|सिक्के कम हैं|Moedas insuficientes|Pas assez de pièces
BUSY|Your builders are busy.|عمال البناء مشغولون.|Tus obreros están ocupados.|आपके बिल्डर व्यस्त हैं।|Seus construtores estão ocupados.|Tes ouvriers sont occupés.
DAILY|Daily city|مدينة اليوم|Ciudad del día|आज का शहर|Cidade do dia|Ville du jour
DAILY_SUB|The same round for everyone in the world.|الجولة نفسها لكل لاعبي العالم.|La misma ronda para todo el mundo.|दुनिया में सबके लिए एक ही राउंड।|A mesma rodada para o mundo todo.|La même manche pour le monde entier.
WEEKLY|Weekly trial|تحدي الأسبوع|Reto semanal|साप्ताहिक परीक्षा|Desafio semanal|Épreuve de la semaine
WEEKLY_SUB|Three rounds, each one harder.|ثلاث جولات، كل واحدة أصعب.|Tres rondas, cada una más difícil.|तीन राउंड, हर एक ज़्यादा कठिन।|Três rodadas, cada uma mais difícil.|Trois manches de plus en plus dures.
STAGE|Round %d of %d|الجولة %d من %d|Ronda %d de %d|राउंड %d / %d|Rodada %d de %d|Manche %d sur %d
SEASON_0|Winter lights|أضواء الشتاء|Luces de invierno|सर्दियों की रोशनी|Luzes de inverno|Lumières d’hiver
SEASON_1|Spring tides|مد الربيع|Mareas de primavera|वसंत की लहरें|Marés de primavera|Marées de printemps
SEASON_2|Summer dunes|كثبان الصيف|Dunas de verano|गर्मियों के टीले|Dunas de verão|Dunes d’été
SEASON_3|Autumn embers|جمر الخريف|Brasas de otoño|पतझड़ के अंगारे|Brasas de outono|Braises d’automne
SEASON_SUB|Seven special rounds this season. Play them any time.|سبع جولات خاصة هذا الموسم. العبها متى شئت.|Siete rondas especiales. Juégalas cuando quieras.|इस मौसम के सात ख़ास राउंड। जब चाहें खेलें।|Sete rodadas especiais. Jogue quando quiser.|Sept manches spéciales. Joue quand tu veux.
DONE|Done|تم|Hecho|पूरा|Feito|Terminé
DUEL|Challenge a friend|تحدَّ صديقاً|Reta a un amigo|दोस्त को चुनौती दें|Desafie um amigo|Défie un ami
DUEL_SUB|Play a round, then send the code. Your friend gets the same city and tries to beat your score.|العب جولة ثم أرسل الرمز. سيحصل صديقك على المدينة نفسها ويحاول تجاوز نتيجتك.|Juega una ronda y envía el código. Tu amigo tendrá la misma ciudad e intentará superarte.|एक राउंड खेलें, फिर कोड भेजें। आपके दोस्त को वही शहर मिलेगा और वह आपका स्कोर तोड़ने की कोशिश करेगा।|Jogue uma rodada e envie o código. Seu amigo recebe a mesma cidade e tenta superar você.|Joue une manche et envoie le code. Ton ami aura la même ville et tentera de te battre.
DUEL_NEW|New round|جولة جديدة|Nueva ronda|नया राउंड|Nova rodada|Nouvelle manche
ENTER_CODE|Friend code|رمز الصديق|Código de amigo|दोस्त का कोड|Código do amigo|Code d’ami
BAD_CODE|That code is not valid.|هذا الرمز غير صحيح.|Ese código no es válido.|यह कोड सही नहीं है।|Esse código não é válido.|Ce code n’est pas valide.
BEAT|Beat %d|تجاوز %d|Supera %d|%d को हराएँ|Supere %d|Bats %d
DUEL_WON|You beat your friend!|تفوقت على صديقك!|¡Superaste a tu amigo!|आपने दोस्त को हरा दिया!|Você superou seu amigo!|Tu as battu ton ami !
DUEL_LOST|Your friend is still ahead.|صديقك ما زال متقدماً.|Tu amigo sigue por delante.|आपका दोस्त अभी आगे है।|Seu amigo ainda está na frente.|Ton ami garde l’avance.
SHARE|Share|مشاركة|Compartir|शेयर करें|Compartilhar|Partager
SHARE_CLIP|Share clip|شارك المقطع|Compartir clip|क्लिप शेयर करें|Compartilhar clipe|Partager le clip
MAKING_CLIP|Making your clip… %d%%|جارٍ تجهيز المقطع… %d%%|Creando el clip… %d%%|क्लिप बन रही है… %d%%|Criando o clipe… %d%%|Création du clip… %d%%
SHARE_TEXT|I saved %d%% of my city in 60 seconds. Can you beat %d points?|أنقذت %d%% من مدينتي في 60 ثانية. هل تتجاوز %d نقطة؟|Salvé el %d%% de mi ciudad en 60 segundos. ¿Superas %d puntos?|मैंने 60 सेकंड में अपने शहर का %d%% बचाया। क्या आप %d अंक से आगे जा सकते हैं?|Salvei %d%% da minha cidade em 60 segundos. Você supera %d pontos?|J’ai sauvé %d%% de ma ville en 60 secondes. Peux-tu battre %d points ?
CODE_TEXT|Code: %s|الرمز: %s|Código: %s|कोड: %s|Código: %s|Code : %s
COPIED|Copied|تم النسخ|Copiado|कॉपी हो गया|Copiado|Copié
GIFT|Daily gift|هدية اليوم|Regalo del día|आज का उपहार|Presente do dia|Cadeau du jour
GIFT_SUB|Collect it any day. Missing a day never resets anything.|اجمعها في أي يوم. الغياب لا يُفقدك أي شيء.|Recógelo cualquier día. Si faltas, no pierdes nada.|किसी भी दिन लें। एक दिन छूटने से कुछ नहीं खोता।|Pegue em qualquer dia. Faltar um dia não zera nada.|Récupère-le n’importe quel jour. Rien ne se perd si tu en rates un.
CLAIM|Collect|اجمع|Recoger|लें|Coletar|Récupérer
RANKS|World ranking|الترتيب العالمي|Clasificación mundial|विश्व रैंकिंग|Ranking mundial|Classement mondial
RANKS_OFF|Sign in to Google Play Games to see world and friend rankings.|سجّل الدخول إلى Google Play Games لرؤية ترتيب العالم والأصدقاء.|Inicia sesión en Google Play Games para ver la clasificación mundial y de amigos.|दुनिया और दोस्तों की रैंकिंग देखने के लिए Google Play Games में साइन इन करें।|Entre no Google Play Games para ver o ranking mundial e de amigos.|Connecte-toi à Google Play Games pour voir les classements mondial et amis.
LANGUAGE|Language|اللغة|Idioma|भाषा|Idioma|Langue
MUSIC|Music|الموسيقى|Música|संगीत|Música|Musique
SOUND|Sound|الأصوات|Sonido|आवाज़|Som|Sons
HAPTICS|Vibration|الاهتزاز|Vibración|कंपन|Vibração|Vibration
CALM|Less camera shake|اهتزاز أقل للكاميرا|Menos temblor de cámara|कैमरा कम हिलाएँ|Menos tremor de câmera|Moins de secousses
QUALITY|Graphics|الرسوميات|Gráficos|ग्राफ़िक्स|Gráficos|Graphismes
Q_0|Auto|تلقائي|Auto|ऑटो|Auto|Auto
Q_1|Light|خفيفة|Ligero|हल्का|Leve|Léger
Q_2|Medium|متوسطة|Medio|मध्यम|Médio|Moyen
Q_3|High|عالية|Alto|उच्च|Alto|Élevé
PRIVACY|Ad privacy choices|خيارات خصوصية الإعلانات|Privacidad de anuncios|विज्ञापन गोपनीयता विकल्प|Privacidade dos anúncios|Confidentialité des pubs
ANALYTICS|Share play statistics|مشاركة إحصاءات اللعب|Compartir estadísticas|खेल के आँकड़े साझा करें|Compartilhar estatísticas|Partager les statistiques
A_first|First rescue|أول إنقاذ|Primer rescate|पहला बचाव|Primeiro resgate|Premier sauvetage
A_stars10|Collect 10 stars|اجمع 10 نجوم|Consigue 10 estrellas|10 सितारे जुटाएँ|Junte 10 estrelas|Gagne 10 étoiles
A_stars50|Collect 50 stars|اجمع 50 نجمة|Consigue 50 estrellas|50 सितारे जुटाएँ|Junte 50 estrelas|Gagne 50 étoiles
A_stars150|Collect all 150 stars|اجمع كل النجوم الـ150|Consigue las 150 estrellas|सभी 150 सितारे जुटाएँ|Junte as 150 estrelas|Gagne les 150 étoiles
A_perfect|Save 100% of a city|أنقذ المدينة 100%|Salva el 100% de una ciudad|शहर का 100% बचाएँ|Salve 100% de uma cidade|Sauve 100 % d’une ville
A_noloss10|Win 10 rounds without losing a building|فُز بـ10 جولات دون خسارة مبنى|Gana 10 rondas sin perder edificios|बिना इमारत खोए 10 राउंड जीतें|Vença 10 rodadas sem perder prédios|Gagne 10 manches sans perdre de bâtiment
A_close|Win with under 45% of the city left|فُز مع بقاء أقل من 45% من المدينة|Gana con menos del 45% de la ciudad|45% से कम शहर बचने पर भी जीतें|Vença com menos de 45% da cidade|Gagne avec moins de 45 % de la ville
A_cat5|Entertain the giant cat 5 times|سلِّ القط العملاق 5 مرات|Entretén al gato gigante 5 veces|विशाल बिल्ली को 5 बार खिलाएँ|Distraia o gato gigante 5 vezes|Amuse le chat géant 5 fois
A_orbs50|Catch 50 energy orbs|التقط 50 كرة طاقة|Atrapa 50 orbes de energía|50 ऊर्जा गोले पकड़ें|Pegue 50 orbes de energia|Attrape 50 orbes d’énergie
A_moves200|Move 200 buildings|حرّك 200 مبنى|Mueve 200 edificios|200 इमारतें हटाएँ|Mova 200 prédios|Déplace 200 bâtiments
A_all10|Beat all 10 disasters|تغلّب على الكوارث العشر|Supera los 10 desastres|सभी 10 आपदाओं को हराएँ|Vença os 10 desastres|Surmonte les 10 catastrophes
A_daily7|Finish 7 daily cities|أكمل 7 مدن يومية|Completa 7 ciudades del día|7 दैनिक शहर पूरे करें|Complete 7 cidades do dia|Termine 7 villes du jour
A_weekly|Finish a weekly trial|أكمل تحدي أسبوع|Completa un reto semanal|एक साप्ताहिक परीक्षा पूरी करें|Complete um desafio semanal|Termine une épreuve de la semaine
A_duel|Beat a friend’s score|تجاوز نتيجة صديق|Supera a un amigo|दोस्त का स्कोर तोड़ें|Supere um amigo|Bats le score d’un ami
A_up10|Buy 10 upgrades|نفّذ 10 تطويرات|Compra 10 mejoras|10 अपग्रेड करें|Compre 10 melhorias|Achète 10 améliorations
A_city5|Reach Aeropolis|صِل إلى إيروبوليس|Llega a Aerópolis|एयरोपोलिस पहुँचें|Chegue a Aerópolis|Atteins Aéropolis
UNLOCKED|Achievement unlocked|إنجاز جديد|Logro desbloqueado|उपलब्धि मिली|Conquista desbloqueada|Trophée débloqué
'''
rows=[l.split('|') for l in T.strip().split('\n')]
for r in rows: assert len(r)==7,(len(r),r)
assert len({r[0] for r in rows})==len(rows)
for r in rows:
    for c in r[2:]: assert c.count('%')==r[1].count('%'),r
out=os.path.join(os.path.dirname(__file__),'..','assets','i18n','text.csv')
with open(out,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['keys','en','ar','es','hi','pt','fr']); w.writerows(rows)
print(len(rows),'keys')

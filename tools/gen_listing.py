"""Writes store/listing/<Play locale>/{title,short,full}.txt and checks Google Play's limits."""
import os
R=os.path.join(os.path.dirname(__file__),'..','store','listing')
L={
'en-US':("Panicopolis: Save the City","Save a tiny city from floods, meteors and one giant cat. 60 seconds a round.",
"""A disaster is coming. You have 60 seconds.

Your modern city stands on the face of a clock: glass towers, family homes, a hospital and a power plant. Drag homes to high ground, raise walls against the sea, blast meteors, rewire the power grid and distract a giant cat with a ball of yarn.

TEN DISASTERS
Fire, flood, meteors, sandstorm, shortage, earthquake, storm, blackout, gravity glitch and a cat the size of a tower. Each one is played in its own way.

QUICK ROUNDS
Every round lasts one minute. Easy to learn, hard to finish with three stars.

GROW YOUR CITY
50 levels in 5 cities. Upgrade 7 kinds of building and watch them change.

NEW CHALLENGES
• A daily city, the same for every player in the world
• A weekly trial in three rounds
• Seasonal rounds
• Challenge a friend with a short code

FAIR PLAY
• Works offline
• No forced ads. Video ads are always your choice
• Missing a day never costs you anything

How much of the city can you save?"""),
'ar':("Panicopolis: مدينة الـ60 ثانية","أنقذ مدينة صغيرة من الفيضانات والنيازك وقط عملاق. كل جولة 60 ثانية.",
"""الكارثة قادمة، ولديك 60 ثانية.

مدينتك العصرية تقف على وجه ساعة: أبراج زجاجية وبيوت ومستشفى ومحطة كهرباء. اسحب المنازل إلى الأرض المرتفعة، وابنِ الجدران في وجه البحر، وفجّر النيازك، وأعد توصيل الكهرباء، وألهِ قطاً عملاقاً بكرة صوف.

عشر كوارث
حريق وفيضان ونيازك وعاصفة رملية ونقص موارد وزلزال وعاصفة وانقطاع كهرباء وخلل في الجاذبية وقط بحجم برج. لكل كارثة طريقة لعب خاصة.

جولات سريعة
كل جولة دقيقة واحدة. سهلة التعلم، وصعبة الإنهاء بثلاث نجوم.

طوّر مدينتك
50 مستوى في 5 مدن. طوّر 7 أنواع من المباني وشاهد شكلها يتغير.

تحديات متجددة
• مدينة يومية واحدة لكل لاعبي العالم
• تحدي أسبوعي من ثلاث جولات
• جولات موسمية
• تحدَّ صديقاً برمز قصير

لعب عادل
• تعمل دون إنترنت
• لا إعلانات إجبارية، ومشاهدة الفيديو اختيارك دائماً
• غيابك يوماً لا يُفقدك شيئاً

كم ستنقذ من المدينة؟"""),
'es-419':("Panicopolis: Salva la ciudad","Salva una ciudad de inundaciones, meteoritos y un gato gigante en 60 segundos.",
"""Se acerca un desastre. Tienes 60 segundos.

Tu ciudad moderna está sobre la esfera de un reloj: torres de cristal, casas, un hospital y una central eléctrica. Lleva las casas a zonas altas, levanta muros contra el mar, destruye meteoritos, reconecta la electricidad y distrae a un gato gigante con un ovillo.

DIEZ DESASTRES
Incendio, inundación, meteoritos, tormenta de arena, escasez, terremoto, tormenta, apagón, fallo de gravedad y un gato del tamaño de una torre. Cada uno se juega de forma distinta.

RONDAS RÁPIDAS
Cada ronda dura un minuto. Fácil de aprender, difícil de terminar con tres estrellas.

HAZ CRECER TU CIUDAD
50 niveles en 5 ciudades. Mejora 7 tipos de edificio y mira cómo cambian.

RETOS NUEVOS
• Una ciudad diaria, igual para todo el mundo
• Un reto semanal de tres rondas
• Rondas de temporada
• Reta a un amigo con un código corto

JUEGO LIMPIO
• Funciona sin conexión
• Sin anuncios obligatorios: los videos son siempre opcionales
• Si faltas un día, no pierdes nada

¿Cuánto podrás salvar?"""),
'hi-IN':("Panicopolis: शहर बचाओ","बाढ़, उल्का और विशाल बिल्ली से छोटे शहर को बचाएँ। हर राउंड 60 सेकंड।",
"""आपदा आ रही है। आपके पास 60 सेकंड हैं।

आपका आधुनिक शहर एक घड़ी पर बसा है: काँच के टावर, घर, अस्पताल और बिजलीघर। घरों को ऊँची ज़मीन पर खींचें, समुद्र के सामने दीवार बनाएँ, उल्का उड़ाएँ, बिजली दोबारा जोड़ें और विशाल बिल्ली को ऊन के गोले से बहलाएँ।

दस आपदाएँ
आग, बाढ़, उल्कापिंड, रेत का तूफ़ान, संसाधनों की कमी, भूकंप, तूफ़ान, बिजली गुल, गुरुत्वाकर्षण गड़बड़ी और टावर जितनी बड़ी बिल्ली। हर आपदा खेलने का तरीका अलग है।

छोटे राउंड
हर राउंड एक मिनट का है। सीखना आसान, तीन सितारे पाना मुश्किल।

अपना शहर बढ़ाएँ
5 शहरों में 50 लेवल। 7 तरह की इमारतें अपग्रेड करें और उन्हें बदलते देखें।

नई चुनौतियाँ
• दुनिया भर के लिए एक ही दैनिक शहर
• तीन राउंड की साप्ताहिक परीक्षा
• मौसम के ख़ास राउंड
• छोटे कोड से दोस्त को चुनौती दें

निष्पक्ष खेल
• बिना इंटरनेट चलता है
• कोई ज़बरदस्ती विज्ञापन नहीं, वीडियो देखना हमेशा आपकी मर्ज़ी
• एक दिन छूटने से कुछ नहीं खोता

आप कितना शहर बचा पाएँगे?"""),
'pt-BR':("Panicopolis: Salve a cidade","Salve uma cidade de enchentes, meteoros e um gato gigante em 60 segundos.",
"""Um desastre está chegando. Você tem 60 segundos.

Sua cidade moderna fica no mostrador de um relógio: torres de vidro, casas, um hospital e uma usina. Arraste as casas para o alto, erga muros contra o mar, destrua meteoros, religue a energia e distraia um gato gigante com um novelo.

DEZ DESASTRES
Incêndio, enchente, meteoros, tempestade de areia, escassez, terremoto, tempestade, apagão, falha na gravidade e um gato do tamanho de uma torre. Cada um se joga de um jeito.

RODADAS RÁPIDAS
Cada rodada dura um minuto. Fácil de aprender, difícil de terminar com três estrelas.

FAÇA SUA CIDADE CRESCER
50 níveis em 5 cidades. Melhore 7 tipos de prédio e veja como eles mudam.

NOVOS DESAFIOS
• Uma cidade diária igual para o mundo todo
• Um desafio semanal em três rodadas
• Rodadas da estação
• Desafie um amigo com um código curto

JOGO JUSTO
• Funciona sem internet
• Sem anúncios forçados: os vídeos são sempre opcionais
• Faltar um dia não faz você perder nada

Quanto da cidade você consegue salvar?"""),
'fr-FR':("Panicopolis : sauve la ville","Sauve une ville des inondations, des météores et d’un chat géant en 60 s.",
"""Une catastrophe arrive. Tu as 60 secondes.

Ta ville moderne repose sur le cadran d’une montre : tours de verre, maisons, un hôpital et une centrale. Glisse les maisons en hauteur, dresse des murs contre la mer, détruis les météores, rebranche le courant et occupe un chat géant avec une pelote de laine.

DIX CATASTROPHES
Incendie, inondation, météores, tempête de sable, pénurie, séisme, orage, panne de courant, bug de gravité et un chat grand comme une tour. Chacune se joue à sa manière.

DES MANCHES RAPIDES
Une minute par manche. Facile à apprendre, difficile à finir avec trois étoiles.

FAIS GRANDIR TA VILLE
50 niveaux dans 5 villes. Améliore 7 types de bâtiments et regarde-les changer.

DE NOUVEAUX DÉFIS
• Une ville du jour identique pour le monde entier
• Une épreuve de la semaine en trois manches
• Des manches de saison
• Défie un ami avec un code court

FAIR-PLAY
• Fonctionne hors ligne
• Aucune pub imposée : les vidéos sont toujours facultatives
• Rater un jour ne te fait rien perdre

Quelle part de la ville sauveras-tu ?""")}
for k,(t,s,f) in L.items():
    assert len(t)<=30 and len(s)<=80 and len(f)<=4000,(k,len(t),len(s))
    os.makedirs(f'{R}/{k}',exist_ok=True)
    for n,x in (('title',t),('short',s),('full',f)): open(f'{R}/{k}/{n}.txt','w').write(x+'\n')
    print(k,len(t),len(s),len(f))

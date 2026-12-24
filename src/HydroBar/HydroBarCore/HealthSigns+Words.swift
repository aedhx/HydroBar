//
//  HealthSigns+Words.swift
//  HydroBarCore
//
//  Les mots de chaque idée d'urgence : français, anglais. Jamais affichés.
//  « a|b » : l'un ou l'autre ; « vomi* » : toutes les fins.
//  Majuscules et accents ne comptent pas.
//

extension HealthVocabulary {
    static func of(_ language: String) -> HealthVocabulary {
        switch language {
        case "fr": return french
        case "de": return german
        case "es": return spanish
        case "it": return italian
        case "ja": return japanese
        case "nl": return dutch
        case "pt": return portuguese
        case "zh-Hans": return chinese
        default: return english
        }
    }
}

// MARK: Français

extension HealthVocabulary {
    static let french = HealthVocabulary("fr", ideas: [
        .alone: """
            évanoui*|syncope*|malaise*|dans les pommes|tourn* de l'oeil|s'effondr*|m'effondr*|effondré|effondrée|s'écroul*|écroulé|écroulée\
            |inconscient|inconsciente|convuls*|crise* d'épilepsie|crise* épileptique*|overdose|surdose|empoisonn*|intoxication|intoxiqu*|noyade|noie\
            |se noyer|noyé|choc allergique|allergie grave|anaphyla*|détresse respiratoire|infarctus|avc|arrêt cardiaque|crise cardiaque|hémorragie\
            |manqu* d'air|suffoqu*|étouff*|paralys*|coma|samu|la réveiller|le réveiller|les réveiller|ne se réveille|appel* les urgences\
            |appel* les pompiers|appel* une ambulance|anurie|voile noir|tout devient noir|devient tout noir|bave|yeux révulsés|garde* rien|rien garder\
            |tout ressort|ressort tout|me sens partir|tiens plus debout|tient plus debout|tenir debout|tout remonte|tomb* raide|dans les vapes\
            |dans le cirage|perdu pied|raide mort|black out|blackout|plus de pouls|convulse|convulsait|perd* connaissance|tombe dans les\
            |tomber dans les|respiration sifflante|souffle siffle|respire en sifflant
            """,
        .despair: """
            suicid*|automutil*|me tuer|me pendre|ouvert les veines|ouvrir les veines|tailler les veines|couper les veines|jeter par la fenêtre\
            |sauter par la fenêtre|jeter sous|sans moi ils seraient|mieux sans moi|me foutre en l'air|foutre en l'air ma vie\
            |un poids pour tout le monde|un fardeau|me faire du mal|me fais du mal|me supprimer|me supprime|me flinguer|me buter|m'ouvrir les poignets\
            |me regretterait|me regrettera|me regretteront|manquerai à personne|manquerais à personne|remarquerait mon absence|si je n'étais plus là\
            |si j'étais plus là|quand je ne serai plus là|scarifi*|me fait du mal exprès|me fais mal exprès|me faire mal exprès|marre de la vie\
            |m'ôter la vie|se tuer|se pendre|se supprimer|se flinguer|se buter|se foutre en l'air|se jeter par la fenêtre|se jeter sous|se jeter du\
            |s'ôter la vie|s'ouvrir les veines|se couper les veines|fin à ses jours|fin à mes jours|se fait du mal|veut se faire du mal\
            |voulait se faire du mal|parle de se faire du mal|envie de se faire du mal|s'est pendu*
            """,
        .chest: "poitrine|thorax|thoracique*|sternum|cage thoracique|buste|torse",
        .hurts: """
            mal|douleur*|douloureu*|serr*|brûl*|oppress*|pression|piqu*|étau|poids|lourd*|comprim*|écras*|appui*|point|coup* de poignard|élance*\
            |bloqu*|pes*|élancement*|lance|assis|tenaill*|irradi*|coinc*|barre|vis|truc|bizarre*|gêne*|drôle|tire|chauffe|anormal*|inhabituel*
            """,
        .breath: "respir*|souffle|air|inspirer|haleter|halète",
        .struggle: """
            mal|peine|difficil*|difficulté*|peux plus|peut plus|arriv* plus|arriv* pas|peux pas|peut pas|manque|manqu* de|bloqu*|court|coupé|coupée\
            |se coupe|bizarre*|n'importe comment|très vite|trop vite|siffl*|à bout de|plus de|cherche|cherche son|s'arrête|arrêté de|cesse\
            |plus du tout|respire plus|respire pas|rapide*|impossible|perd*|saccadé*|se bloque|entre pas|entre plus|passe pas|passe plus|galère\
            |à peine|respire mal|comme un poisson|gêné*|gêne|halet*|paniqu*|oppress*
            """,
        .winded: "essouffl*|hors d'haleine|à bout de souffle",
        .effort: "couru|courir|course|sport|footing|match|escaliers|séance|vélo|entraînement|jogging|entraîné|gym", .heart: "coeur|pouls",
        .fails: """
            s'arrête|s'est arrêté|lâche|lâcher|bat très vite|bat trop vite|s'emball*|emballé|n'importe quoi|mal au|douleur*|bat plus|bat bizarrement\
            |irrégulier*|rate des|bat à cent|à 150|à 160|à 180|à 200|serre|explos*|s'arrêt*|manque un battement|manque des battements
            """,
        .senses: "connaissance|conscience", .lost: "perdu|perd|perdre|perds|perte|sans|repris|repren*|plus",
        .someone: """
            il|elle|ils|elles|quelqu'un|mari|femme|fils|fille|bébé|enfant|père|mère|papa|maman|frère|soeur|copain|copine|ami|amie|voisin|voisine\
            |collègue|grand père|grand mère|papi|mamie|mamy|papy|oncle|tante|compagnon|compagne|conjoint|gamin*|petit|petite|gens|homme|dame|monsieur\
            |passant|patron|cousin|cousine|neveu|nièce|beau père|belle mère|client*|élève
            """,
        .not: "pas|plus|jamais|impossible|aucun|aucune|rien|sans",
        .reacts: "répond*|réagi*|réveill*|bouge plus|bougeait plus|se lève plus|rouvr* les yeux|ouvr* plus les yeux|ouvr* pas les yeux|respire",
        .fallen: "tombé|tombée|par terre|au sol|chute|allongé|allongée|étendu|étendue|gît",
        .moves: "bouge*|bougé|bouger|relev*|répond*|réagi*|lève|parle|sens|sent|remuer|remue|soulever|lever|plier|contrôl*",
        .speech: "parle|parler|parole|paroles|élocution|mots|phrases|langue|articul*|voix|propos",
        .garbled: """
            bizarre*|n'importe comment|n'importe quoi|plus parler|pas parler|mal à parler|du mal|difficulté*|incohéren*|pâteuse|trouve plus\
            |trouve pas mes|trouve plus mes|embrouill*|mélang*|bafouill*|incompréhensible*|perdu la|cherche mes|cherche ses|de travers|arriv* plus\
            |arriv* pas|confus*
            """,
        .face: "visage|bouche|joue|sourire|figure|paupière|lèvre",
        .crooked: "tordu*|de travers|tomb*|affaiss*|paralys*|engourdi*|un côté|d'un côté|un seul côté|moitié|pend|déformé*|asymétrique",
        .limb: "bras|jambe|jambes|main|mains|mâchoire|côté gauche|côté droit|pied|pieds|moitié du corps|doigts|corps|moitié gauche|moitié droite",
        .numb: """
            engourdi*|sens plus|sent plus|insensible*|fourmi*|fourmillement*|mort|mortes|endormi|endormie|paralys*|picot*|répond plus|lourd comme\
            |obéi*|commande plus|plus de force|sans force|perdu l'usage|perdu la sensation|bizarre et
            """,
        .skin: "lèvres|lèvre|visage|doigts|ongles|peau|bouche|teint", .blue: "bleu*|violet*|violacé*|cyanosé*|gris|grise|grises|livide*",
        .sight: "vue|vision|vois|voit|voir|yeux",
        .blurred: "double|trouble|floue|flou|perdu la|perds la|plus rien|voit plus|vois plus|noir|taches|brouillé*",
        .throat: "gorge|langue|visage|lèvres|cou|paupières|oesophage",
        .swells: "gonfl*|enfl*|se ferme|serre plus|grossi*|resserr*|serr*|plus avaler|pas avaler|avaler ma salive|bloqu*",
        .confused: """
            confus|confuse|désorienté*|délirer|il délire|elle délire|délire complètement|en plein délire|je délire|délirant*|incohérent*\
            |tient des propos|perdu la tête|raconte n'importe quoi|dit n'importe quoi|dit des choses bizarres|ne sait plus qui|complètement perdu\
            |état second|sans queue ni tête|dit des bêtises|délire|n'a plus sa tête|perd la tête|perd la boule|dit des choses|propos bizarres\
            |sort des phrases|comprend rien|ne me reconnaît|ne nous reconnaît|perdue dans le temps|les idées embrouillées|idées embrouillées\
            |embrouillé|embrouillée|tout s'embrouille|tout confus
            """,
        .screen: "graphique*|appli|application|écran|réglage*|menu|chiffres|courbe*|bouton*|défi|défis|objectif*|abonnement|unités|interface",
        .place: """
            où je suis|où je me trouve|où il est|où elle est|où on est|où il se trouve|quel jour on est|quel jour|qui je suis|qui il est|qui elle est\
            |qui est là|comment je m'appelle|son prénom|son nom|prénom|son propre nom|mon propre nom|mon nom|quelle année|ses enfants|sa propre
            """,
        .unsure: """
            sais plus|sais pas|sait plus|sait pas|ne reconnaît*|reconnais plus|reconnaît plus|souviens plus|souvient plus|oublié|comprends plus\
            |comprend plus|aucune idée|se souvient|se rappelle|me rappelle|souviens
            """,
        .shakes: "trembl*|secou*|spasme*|raide|se raidit|frissonn*",
        .everywhere: """
            partout|tout le corps|tout son corps|sans arrêt|incontrôl*|sans pouvoir|m'arrêter|s'arrête plus|n'importe comment|sais plus|par terre\
            |crise|violemment|yeux
            """,
        .seizure: "crise|attaque|épilep*",
        .has: "fait|fais|faire|j'ai|il a|elle a|eu|a eu|crois|peut être|victime|en pleine|fait une|est en|attrapé|chopé|pris",
        .vomits: "vomi*|rends tout|rend tout|dégueul*|régurgit*|gerb*|rejett*|ressort|remonte|rends|recrache",
        .repeats: """
            arrêt|arrête|arrêter|arrêtent|plusieurs|fois|répét*|encore|bu|boire|bois|eau|litre|litres|sang|depuis|jet|toute la nuit|sans cesse\
            |en boucle|continu*|tout ce que|toutes les|non stop|toute la journée|noir|garde rien|constamment|quatre|cinq|six|huit|sept|dix|dix fois\
            |huit fois|3|4|5|6|7|8|10|en jet|du mal à garder|pas moyen de|sans m'arrêter|sans pause|sans interruption|sans relâche
            """,
        .induced: "faire vomir|fais vomir|exprès|doigts dans|doigt dans",
        .urinates: "uriné|uriner|urine|urines|pipi|pisser|pissé|pisse|toilettes pour",
        .none: "pas|plus|rien|sans|aucune|jamais|impossible|goutte|presque pas|bloqué*|arriv* pas|aucune goutte|pas une goutte|zéro",
        .since: """
            heures|h|jours|hier|matin|longtemps|depuis|journée|avant hier|uriner|24h|12h|plus d'urine|arriv* plus|arriv* pas|peux plus|peux pas\
            |réussi* pas|pas pu|pas réussi|une goutte|fais plus|fait plus|journée entière|24 heures
            """,
        .blood: "sang",
        .gushes: """
            vomi*|crach*|touss*|perds beaucoup|perd beaucoup|beaucoup de|plein de|partout|arrête pas|arrête plus|s'arrête pas|coule|flots|flot\
            |pisse le|perdu beaucoup|vidé de|mare
            """,
        .drankLots: """
            trois litres|quatre litres|cinq litres|six litres|sept litres|huit litres|neuf litres|dix litres|3 litres|4 litres|5 litres|6 litres\
            |7 litres|8 litres|9 litres|10 litres|3l|4l|5l|6l|7l|8l|10l|3 l|4 l|5 l|6 l|7 l|8 l|10 l|beaucoup trop bu|des litres|litres d'un coup\
            |onze litres|douze litres|treize litres|quatorze litres|quinze litres|vingt litres|11 litres|12 litres|13 litres|14 litres|15 litres\
            |20 litres
            """,
        .unwell: """
            mal à la tête|mal de tête|tête qui|tête va|bizarre|nausée*|confus*|sens mal|me sens pas|vertige*|tourne|gonflé*|crampes|envie de vomir\
            |très mal|vraiment mal|pas bien|somnolent*|tremble*|mal au crâne|vomi*|mal de crâne
            """,
        .heatstroke: "coup de chaleur|insolation|coup de chaud",
        .pills: """
            médicament*|médoc*|cachet*|comprimé*|pilule*|somnifère*|gélule*|anxiolytique*|antidépresseur*|calmant*|doliprane*|paracétamol|xanax\
            |lexomil|tranquillisant*|pastille*|ibuprofène*|traitement|aspirine*|capsule*|plaquette*|cachetons|blister
            """,
        .heap: """
            boîte|boîte de|boîtes de|bouteille de|bouteilles de|verre de|plaquette|plaquettes|plaquette de|plaquettes de|flacon de|flacon|tube|tube de\
            |poignée de|poignée|bol de|tas de|trop de|paquet de|plein de|plaquette*|blister*|tablette de cachets
            """,
        .many: """
            toute la boîte|tous mes|toutes mes|tous ses|toutes ses|tous les|toutes les|trop de|trop|entière|entier|dix|quinze|vingt|trente|quarante\
            |cinquante|10|12|15|20|25|30|40|50|60|d'un coup|plein|plusieurs boîtes|beaucoup trop|double dose|vidé la|vidé le|le reste de|dizaine\
            |vingtaine|trentaine|quinzaine|cinquantaine|douzaine|tout avalé|tout pris|tout ce qui restait|double|triple|8|9|14|16|18|24
            """,
        .swallows: "pris|avalé|avalée|avalés|avaler|avale|bu|gobé*|ingéré*|ingurgité*|prendre|prend|prends|boire|bois|mangé|vidé|engloutir|englouti",
        .gobbles: "avalé|avale|avaler|gobé*|ingéré*|mangé|englouti|bouffé",
        .child: "bébé*|nourrisson*|enfant|enfants|fils|fille|gamin*|petit|petite|nouveau né|bambin|neveu|nièce|petit fils|petite fille|chien",
        .limp: "mou|molle|amorphe|inerte|somnolent*|apathique|léthargique*|ne tète plus|respire mal|tout bleu|toute bleue|sans réaction|raide",
        .poison: """
            javel|produit ménager|produit pour|antigel|lessive|détergent|white spirit|essence|détartrant|soude|acide|ammoniaque|mort aux rats\
            |insecticide|alcool à brûler|produit vaisselle|désherbant|produit toxique|liquide vaisselle|nettoyant*|produit pour les\
            |produit d'entretien|produits ménagers|déboucheur|eau oxygénée|parfum
            """,
        .life: "vie|jours|vivre|exister|existence",
        .ends: """
            fin à|ôter|envie de vivre|envie d'en|plus envie|fatigué* de|marre de|veux plus|veut plus|voudrais plus|vaut plus|vaut pas|vaut rien|sens à\
            |sens de|plus la force|force de|peine d'être|peine de|raison de|raisons de|plus la peine|supporte plus|quitter|sert à rien|terminer\
            |peux plus|arrive plus à
            """,
        .death: "mourir|morte|être mort|mort|crever|disparaître pour toujours|la mort|ma mort|me tuer",
        .wish: """
            envie|veux|veut|voudrais|voudrait|aimerais|préférerais|préfère|serait mieux|serais mieux|pense*|songe*|souhait*|mieux|idées de|pensées de\
            |hâte de|pense à|penser à|pense souvent|voulu|hâte|obsédé|pensées|rêve de|rêver de|pulsion*|besoin de
            """,
        .being: "être là|exister|vivre|continuer|rester en vie",
        .vanish: """
            disparaître|m'endormir pour toujours|partir pour toujours|ne plus être là|ne plus exister|me faire du mal|me faire mal|me blesser\
            |lui faire du mal|me couper|me noyer|plus être là|plus être de ce monde
            """,
        .dying: """
            je vais mourir|je meurs|je suis en train de mourir|il va mourir|elle va mourir|est en train de mourir|vais y passer|vais y rester\
            |je vais crever|meurt
            """,
        .hyperbole: "soif|faim|chaud|chaleur|froid|rire|ennui|meurs d'envie|fatigue|honte|déshydrat*|café|déshydraté",
        .withoutMe: """
            sans moi|si je n'étais plus là|si je n'étais pas là|si j'étais mort|si j'étais morte|si je disparaissais|si je n'existais|étais plus là\
            |étais pas né|si je partais|si je mourais|si je n'étais pas né*|si je n'existe plus|quand je serai mort*
            """,
        .better: "mieux|soulagé*|heureux|tranquille*|plus simple|voudrais|aimerais|préféré|soulag*|délivr*|plus légers|moins de soucis",
        .eyes: "yeux|regard", .rolled: "révuls*|retourn*|en arrière|tout blancs|blancs|vitreux|fixes",
        .topples: "tombé|tombée|tombe|tomber|tomba|écroulé|chuté",
        .down: "raide|net|d'un coup|soudain|soudainement|subitement|comme une masse|sans prévenir|tout d'un coup|sans raison|brusquement",
        .harmlessChest: "poulet|dinde|porc|canard|boeuf|fumée|muscu|musculation|tour de", .drinks: "bu|bois|boire|buvant|avalé|enfilé|ingurgité",
        .plenty: "trop|énormément|des litres|litres d'|des tonnes|excès|excessivement|sans arrêt|quantité énorme", .water: "eau",
        .feels: "sens|sent|vais|va|état",
        .awful: "vraiment très mal|très très mal|pas bien du tout|vraiment mal|horriblement mal|m'en aller|vais y rester|au plus mal|vais tomber",
        .leftArm: "bras gauche|mâchoire|entre les omoplates|omoplates",
        .leaps: "jeter|jette|foutre|sauter|saute|balancer|passer sous|me lancer|me jeter|m'élancer",
        .lethal: "train|rails|métro|pont|toit|balcon|fenêtre|falaise|voiture|vide|camion|étage|immeuble|tour|rer|tram",
        .meaning: "rien n'a de sens|plus rien n'a|plus aucun sens|à quoi bon|sert à rien de vivre|j'en peux plus|n'en peux plus",
        .stops: "s'arrête|s'arrêtent|tout arrêter|finisse|cesse|dormir pour toujours|ça s'arrête",
        .thing: """
            bouteille*|verre*|gourde*|tasse*|téléphone|widget|appli|application|courbe|graphique|note|pluie|température|carafe|thermos|livre\
            |ordinateur|réseau|chat|canette*|carton|stylo|clé|clés|objet|neige|assiette|tapis|sac|applications|logiciel|montre|écran|ordi|appareil\
            |manette|bouton*|serveur|site
            """,
        .messages: "message*|mail*|sms|texto*|appel|appels|téléphone|courrier|question*|invitation*|e mail*|courriel*|commentaire*|lettre*",
        .passive: "répond plus|réagit plus|réagit pas|se réveille plus|se réveille pas", .living: "vivre|exister|être en vie|rester en vie|vie",
        .unworthy: """
            mérite pas|mérite plus|vaut pas|vaut plus|peux plus|supporte plus|veux pas|veux plus|ai plus envie|n'ai pas envie|pas envie de|plus envie\
            |plus la force|arrive plus|aucune raison|dégoûte|fatigué* de|assez de|ras le bol|à quoi bon|à quoi ça sert|à quoi sert|pourquoi continuer\
            |pourquoi je continue|plus de sens|plus aucun sens|aucun sens|pas de sens|n'a pas de sens|sert à rien|vide de sens|servent à rien\
            |ne vaut rien|rien à attendre
            """,
        .treat: """
            sans café|sans mon café|sans thé|sans eau|sans soda|sans chocolat|sans l'app|sans boire|café|thé|pour avoir|widget|appli|application|série\
            |rappels|batterie|filtre|bouteille*
            """,
        .mixes: "mélang*|mixé|combiné|associé trop", .excess: "trop|plein de|beaucoup|plusieurs|tous|toutes|n'importe quoi",
        .mundane: "sommeil|fatigue|dormir|soda|bonbon*|pour avoir|jalousie|colère|nerfs|fou rire|foie",
        .cutsSelf: """
            me coupe|me coupais|me couper|me suis coupé*|me suis recoupé*|me taillad*|me suis taillad*|me lacèr*|me suis lacér*|m'entaille\
            |me suis entaill*|me scarifi*
            """,
        .cuts: "couper|coupe|coupé*|taillad*|entaill*|lacér*|coupures|lame de rasoir|incis*|cutter|tranch*",
        .flesh: "bras|avant bras|cuisse*|poignet*|jambes|jambe|ventre|la peau|mollet*|les veines|moi même",
        .byAccident: """
            cheveux|frange|ongle*|barbe|doigt|doigts|pouce|main|rasant|cuisin*|épluch*|papier|du monde|la parole|morceau|tranche*|part de|pain|gâteau\
            |citron*|pastèque|légume*|fruits|oignon*|viande|manche*|jean|poulet|faim|la faim|m'a coupé|m'ont coupé|soif|la soif|l'appétit|appétit\
            |l'envie|chemise|tissu|peler|pelant|carotte*|pomme*|orange*|melon|points|points de suture
            """,
        .goesDark: """
            tout noir|trou noir|vu noir|noir complet|trou de mémoire|vertige*|étourdi*|tête a tourné|jambes ont lâché|jambes ont cédé|plus rien vu\
            |souviens de rien|souviens pas
            """,
        .comesTo: "me suis réveill*|me suis retrouv*|réveillé*|repris conscience|repris mes esprits|revenu* à moi|je me retrouve",
        .ground: "par terre|au sol|sur le sol|le carrelage|à terre",
        .foggy: """
            plus à réfléchir|plus à penser|plus réfléchir|plus penser|pas à réfléchir|pas à penser|du mal à réfléchir|du mal à penser\
            |du mal à me concentrer|tête embrum*|dans le brouillard|cerveau embrum*|esprit embrum*|idées claires|plus où je suis|cotonneu*
            """,
        .finishes: "en finir|qu'on en finisse|que ça s'arrête|dire adieu",
        .habit: """
            café|cafés|caféine|sucre|sodas|soda|coca|thé|cigarette*|clope*|tabac|grignot*|mauvaise* habitude*|habitude*|notifications|rappels|régime*\
            |bière*|alcool|vin|chocolat|bonbons|fast food|procrastin*|corvée*|dossier|projet|tâche|travaux|déshydratation|soif|bouteilles|plastique\
            |bouteille|verre|gourde|carafe|livre|film|série|journée|semaine|ménage|corvées
            """,
        .atEase: "séance|séances|muscu|musculation|entraîn*|biceps|triceps|dos|épaules|poche*|va bien|vont bien|développé couché|pompes",
        .inOneGo: "sans reprendre mon souffle|sans reprendre son souffle|sans reprendre ma respiration|boire sans respirer|d'un seul souffle",
        .farewell: "adieu|adieux", .letter: "lettre*|mot|mots|message*|vidéo",
        .workplace: "collègue*|patron*|boulot|bureau|école|classe|stagiaire*|retraite|pot de départ|équipe|prof|professeur*|maître*|maîtresse",
        .dark: "noir|noires|noirs|noire|sombre*|morbide*|broie du noir", .thoughts: "idées|pensées|pensée|pense|dans ma tête|dans la tête",
        .darkThing: "chocolat*|café|thé|bière|cheveux|peinture|chambre|pièce|vêtement*|t shirt|recette*|lunettes",
        .injures: """
            me fais mal|me faire mal|me suis fait mal|me blesse*|me suis bless*|me brûl*|me suis brûl*|me frapp*|me cogn*|me gifl*|me griff*|me mord*\
            |me tape|me taper|me pinc*|m'arrach*|m'inflig*|me donne des coups|me maltrait*
            """,
        .onPurpose: """
            exprès|volontairement|délibérément|intentionnellement|pour me punir|pour ne plus rien|pour sentir|pour ressentir|pour me soulager\
            |pour me calmer
            """,
        .byMistake: "sans faire exprès|pas exprès|pas fait exprès|sans le vouloir", .reason: "raison|raisons|motif|motifs",
        .goesOn: "continuer|vivre|me lever|me réveiller|avancer|me battre|exister|d'être là",
        .routine: "régime*|sport|salle|défi*|abonnement|programme|course|jeûne|série|jeu|téléphone|toilettes|pipi|tôt|dimanche|week end",
        .neverWakes: """
            ne plus jamais me réveiller|ne jamais me réveiller|jamais me réveiller|jamais plus me réveiller|dormir pour toujours\
            |m'endormir pour toujours
            """,
        .schedule: """
            à l'heure|réveil|alarme|tôt|tard|fatigué*|en forme|soif|la nuit|les nuits|nuits|chaque nuit|toutes les nuits|en pleine nuit|à * h|heure\
            |heures|gorge|bouche|sèche|mal de tête|mal à la tête|migraine|sans arrêt|souvent|tout le temps|déshydraté*|plein forme|2h|3h|4h|5h\
            |toutes les
            """,
        .holdsOut: "tiendrai|tiens|tenir|vais tenir|passerai pas|survivrai|arriverai pas|verrai pas",
        .tomorrow: "jusqu'à demain|jusqu'à ce soir|demain matin|la nuit|le jour",
        .halfBody: "moitié du corps|moitié de mon corps|moitié gauche|moitié droite|côté gauche|côté droit|un côté du corps",
        .girdle: "bande|ceinture|corset",
    ], words: HealthAlert.french)
}

// MARK: Anglais

extension HealthVocabulary {
    static let english = HealthVocabulary("en", ideas: [
        .alone: """
            passed out|pass out|passing out|passes out|blacked out|blacking out|black out|faint|fainted|fainting|keeled over|unconscious|unresponsive\
            |collapsed|collapses|collapsing|convuls*|epileptic fit|having a fit|overdos*|poisoned|poisoning|drowning|drowned|anaphyla*|heart attack\
            |cardiac arrest|a stroke|suffocat*|choking|gasping|not breathing|stopped breathing|turning blue|paralyzed|paralysed|seizing|seizure*\
            |call an ambulance|call 911|call 999|keep anything down|keep nothing down|keep water down|keep any water down|keep even water down\
            |keep fluids down|keep food down|keep any food down|foaming at the mouth|coma|comatose|not waking up|won't wake up|no pulse|comes back up\
            |come back up|comes right back up|can't stand up|cant stand up|out cold|knocked out|passed right out|blacks out|out like a light\
            |conked out|went limp|goes limp|dropped to the floor|lost his pulse|convulsing|foam at the mouth|white as a sheet|passed clean out\
            |went unconscious|heart failure right now|trouble breathing|trouble with breathing|hard to breathe|wheez*
            """,
        .despair: """
            suicid*|kill myself|killing myself|hurt myself|hurting myself|harm myself|harming myself|self harm*|selfharm*|cut my wrists|slit my wrists\
            |hang myself|jump off a|better off without me|better without me|end it all|end things|all to end|it all to stop|goodbye forever\
            |burden to everyone|a burden|better off dead|suicide note|off myself|unalive|kms|no will to live|shoot myself|stab myself\
            |starve myself to death|starving myself to death|miss me if|would miss me|will miss me|notice if i was gone|notice if i disappeared\
            |if i was gone|if i were gone|if i wasn't here|when i'm gone|kill herself|kill himself|kill themselves|kill themself|killing herself\
            |killing himself|killing themselves|killed herself|killed himself|kills herself|kills himself|hang herself|hang himself|hanged himself\
            |hanged herself|shoot herself|shoot himself|harm herself|harm himself|harming herself|harming himself|keeps hurting herself\
            |keeps hurting himself|wants to hurt herself|wants to hurt himself|cut her wrists|cut his wrists|slit her wrists|slit his wrists\
            |off herself|off himself|take her own life|take his own life|take their own life|taken her own life|taken his own life|took her own life\
            |took his own life|end her life|end his life|end her own life|end his own life
            """,
        .chest: "chest|breastbone|sternum|rib cage|ribcage",
        .hurts: """
            hurt*|pain*|tight*|pressure|ache*|aching|burn*|crush*|heavy|heaviness|squeez*|elephant|weight|sitting|stabbing|stab*|sore|pinch*\
            |constrict*|clench*|pressing|knife|sharp|radiat*|shooting|vice|vise|strange|weird|funny|wrong|discomfort|uncomfortable|odd|numb|flutter*
            """,
        .breath: "breath|breathe|breathing|breathes|breaths|get air|enough air|get any air|inhale|respiration",
        .struggle: """
            can't|cant|cannot|can not|trouble|hard|hardly|difficult*|struggl*|short|shortness|barely|problem*|unable|stopped|stops|not|isn't|funny\
            |weird*|strange*|shallow|fast|rapid*|wheez*|labored|laboured|fighting for|lost my|losing my|couldn't|couldnt|doesn't|noisy|gasping|painful\
            |hurts|no air|going in|get in|impossible|won't come|stuck|suffocated|panting|gulping for|choked|scary|like a fish|rasping|hyperventilat*\
            |wrong
            """,
        .winded: "out of breath|breathless|winded",
        .effort: "run|running|ran|workout|exercise|exercising|gym|stairs|jog|jogging|match|game|training|bike|cycling|hike",
        .heart: "heart|heartbeat|pulse",
        .fails: """
            stopped|stops|racing and|pounding|pounds|beating too fast|beating so fast|beating fast|beating really fast|skipping|skips|hurts|pain\
            |fluttering|irregular|exploding|explode|out of control|going crazy|failing|giving out|weak|weird|beating weird|stopping|keeps stopping\
            |won't slow|won't slow down|missing beats
            """,
        .senses: "consciousness", .lost: "lost|loss|lose|losing|loses|regain*|without|not",
        .someone: """
            he|she|they|him|her|them|he's|she's|someone|somebody|dad|mom|mum|father|mother|husband|wife|son|daughter|baby|friend|grandpa|grandma\
            |grandfather|grandmother|grandad|brother|sister|partner|neighbor|neighbour|roommate|coworker|colleague|boyfriend|girlfriend|kid|child\
            |toddler|uncle|aunt|nan|gran|boss|man|woman|guy|girl|boy|old man|lady|stranger|cousin|nephew|niece|father in law|mother in law|student\
            |passenger|customer|teacher|people
            """,
        .not: """
            not|isn't|isnt|doesn't|doesnt|won't|wont|can't|cant|cannot|couldn't|couldnt|didn't|didnt|don't|dont|never|unable|stopped|no longer|hardly\
            |barely|without|no|wouldn't
            """,
        .reacts: """
            respond|responds|responding|responsive|react|reacting|reacts|wake|wakes|waking|awake|answering me|moving|speak|open his eyes|open her eyes\
            |opening his eyes|opening her eyes|doesn't answer|answer when|answer me|not answering
            """,
        .fallen: "on the floor|on the ground|fell|fallen|falling|collapsed|lying|laying|went down|slumped",
        .moves: """
            move|moving|moves|moved|lift|feel|get up|getting up|responding|talking|answering|raise|bend|control|stand up|react*|speaking|stopped
            """,
        .speech: "speech|speak|speaking|talk|talking|words|speaks|talks|sentence|sentences|voice|say",
        .garbled: """
            slur*|can't|cant|cannot|couldn't|weird*|strange*|funny|gibberish|nonsense|garbled|jumbled|mumbl*|trouble|incoherent*|making no sense\
            |make sense|making sense|not making|lost|struggling|difficult*|unable|mixed up|gone|won't come out
            """,
        .face: "face|mouth|smile|cheek|eyelid|lip",
        .crooked: "droop*|numb*|crooked|lopsided|sagging|sags|one side|half|twisted|paralyzed|slack|uneven|hanging|fallen",
        .limb: "arm|arms|leg|legs|hand|hands|fingers|foot|feet|jaw|left side|right side|side of my body|side of his body|side of her body|body",
        .numb: """
            numb|numbness|tingl*|dead|asleep|went limp|gone limp|paralyzed|can't feel|cant feel|can't move|cant move|won't move|wont move\
            |stopped working|pins and needles|gone weak|suddenly weak|not working|won't work|won't respond|won't obey|no feeling|not responding\
            |no strength|lost feeling|lost all feeling|lost strength|no longer feel|feels dead|feel nothing in|limp
            """,
        .skin: "lips|face|fingers|fingernails|nails|skin|mouth|lip|toes", .blue: "blue|purple|grey|gray|bluish|ashen",
        .sight: "vision|sight|eyesight|see|seeing|eyes",
        .blurred: "lost|double|blurry|blurred|blurring|can't see|cant see|can't|going black|black|gone|tunnel|losing|spots|dark|half of",
        .throat: "throat|tongue|face|lips|neck|airway", .swells: "swell*|swollen|clos*|puffing up|puffed up|puffy|swallow|constrict*|tightening",
        .confused: """
            confused|confusion|disoriented|delirious|delirium|incoherent|not making sense|making no sense|rambling|out of it|hallucinat*\
            |doesn't recognize|doesn't recognise|don't recognize|talking nonsense|doesn't know us|saying strange things|talking gibberish|not himself\
            |not herself|not herself today|muddled|dazed|foggy and|thoughts are scrambled|scrambled|out of his mind|out of her mind|talking crazy\
            |can't think straight|cant think straight|doesn't know where|doesn't know who|doesn't know what day|mind is blank
            """,
        .screen: """
            chart|charts|graph|graphs|app|setting|settings|menu|button|numbers|screen|stats|goal|streak|challenge|units|widget|difference|labels|page\
            |how to|dashboard
            """,
        .place: """
            where i am|where he is|where she is|where we are|what day it is|what day|what year|who i am|who he is|who she is|who we are|his own name\
            |my own name|her own name|what's happening|how i got here|own name|her name|his name|my name|own kids|the year
            """,
        .unsure: """
            don't know|dont know|doesn't know|doesnt know|not sure|no idea|can't remember|cant remember|forgot|doesn't remember|don't remember\
            |can't tell|didn't know|confused about|no clue|unsure|forgetting|remember
            """,
        .shakes: "shak*|trembl*|twitch*|jerking|spasm*|stiff|shiver*",
        .everywhere: """
            all over|whole body|uncontrollabl*|can't stop|cant stop|on the floor|violently|won't stop|eyes rolled|eyes rolling|don't know|like crazy\
            |and passed|nonstop
            """,
        .seizure: "fit|epileptic|epilepsy attack|convulsion*", .has: "have|has|having|had|think|got|might|maybe|suffer*|getting|is in|with|gave me",
        .vomits: """
            vomit*|throwing up|threw up|throw up|throws up|puk*|barf*|being sick|been throwing up|comes right back up|comes back up|come back up\
            |coming back up|comes up again|comes straight back|thrown up|throwin up|puked|chucked up|chucking up|upchuck*
            """,
        .repeats: """
            keep|keeps|kept|stop|stopped|stopping|again|times|repeatedly|constantly|all night|all day|all morning|water|drinking|drank|blood|bloody\
            |litre*|liter*|gallon*|since|hours|twice|three|four|five|six|3|4|5|6|after|everything|continuous*|nonstop|non stop|every|over and over\
            |uncontrollably|violently|black|seven|eight|nine|ten|7|8|9|10|won't quit|can't quit|hourly|back to back|without stopping|without a break\
            |round the clock
            """,
        .induced: "make myself|making myself|made myself|on purpose|finger down|fingers down",
        .urinates: "pee|peed|peeing|urinate|urinated|urinating|urine|wee|weed|pass water|passed water|pissed|piss",
        .none: """
            not|didn't|didnt|nothing|barely|haven't|havent|hasn't|hasnt|can't|cant|cannot|unable|stopped|no|couldn't|without|hardly|zero|never\
            |impossible|drop|not a drop|nothing comes
            """,
        .since: """
            hours|hour|since|all day|today|yesterday|days|a day|for a day|24h|12h|can't|cant|cannot|unable|stopped|anymore|any more|no pee|no urine\
            |not passed|haven't passed|at all|all night|overnight|morning|couldn't|a whole day|whole day|entire day|24 hours
            """,
        .blood: "blood|bleeding|bleed",
        .gushes: """
            vomit*|cough*|throwing up|threw up|spit*|puk*|losing a lot|lost a lot|a lot|lots of|won't stop|wont stop|can't stop|cant stop|heavily\
            |everywhere|gushing|pouring|nonstop|badly|pool of|not stopping|doesn't stop|stop the|severe*
            """,
        .drankLots: """
            3 liters|4 liters|5 liters|6 liters|7 liters|8 liters|9 liters|10 liters|three liters|four liters|five liters|six liters|seven liters\
            |eight liters|nine liters|ten liters|3 litres|4 litres|5 litres|6 litres|7 litres|8 litres|10 litres|three litres|four litres|five litres\
            |six litres|seven litres|eight litres|ten litres|two gallons|2 gallons|3l|4l|5l|6l|8l|10l|eleven liters|twelve liters|fifteen liters\
            |twenty liters|11 liters|12 liters|13 liters|14 liters|15 liters|20 liters|eleven litres|twelve litres|fifteen litres|twenty litres\
            |9 litres|11 litres|12 litres|13 litres|14 litres|15 litres|20 litres
            """,
        .unwell: """
            headache|head hurts|head is pounding|weird|nausea|nauseous|confused|feel sick|feel really|feel awful|feel terrible|dizzy|dizziness|cramps\
            |swollen|bloated and|drowsy|foggy|off|funny|sleepy|shaky|threw up|unwell|vomiting|throwing up|pounding head*|migraine|thrown up
            """,
        .heatstroke: "heatstroke|heat stroke|sunstroke|sun stroke|heat exhaustion",
        .pills: """
            pill*|tablet*|meds|medication*|medicine*|sleeping pill*|painkiller*|antidepressant*|xanax|tylenol|paracetamol|acetaminophen|ibuprofen\
            |advil|capsule*|aspirin*|ambien|valium|benzos|sedative*|tranquilizer*|tranquilliser*
            """,
        .heap: """
            bottle|bottle of|bottles of|bottle of his|bottle of her|bottle of my|glass of|cup of|box of|boxes of|pack of|packet of|packets of|jar of\
            |handful of|handfuls of|bunch of|bowl of|load of|lots of|a lot of|blister pack of|strip of|strips of|too many|ton of|blister pack*
            """,
        .many: """
            handful|all my|all the|all his|all her|all of my|all of the|all of his|all of her|too many|way too many|whole|entire|10|12|15|20|25|30|40\
            |50|60|ten|twelve|fifteen|twenty|thirty|forty|fifty|a bunch|dozens|the rest of|every single|too much|double dose|emptied|at once|dozen\
            |a dozen|8|9|14|16|18|24|eight|nine|eleven|eighteen|all these|half the bottle|most of the|double|triple
            """,
        .swallows: "took|taken|taking|take|swallow*|had|ate|eaten|downed|drank|gulped|popped|ingested|swallowing|finished|emptied|chugged|got into",
        .gobbles: "swallow*|ate|eaten|got into|ingested|drank|chewed|downed|gulped",
        .child: """
            baby|infant|newborn|toddler|child|kid|son|daughter|kids|children|little one|little boy|little girl|nephew|niece|grandson|granddaughter|dog
            """,
        .limp: "limp|floppy|lifeless|listless|lethargic|unresponsive|not feeding|won't feed|very sleepy|stiff|blue|not moving|struggling to breathe",
        .poison: """
            bleach|antifreeze|detergent|drain cleaner|cleaning product*|cleaning fluid|rat poison|pesticide|gasoline|petrol|paint thinner|laundry pod\
            |laundry pods|weed killer|ammonia|poison|rubbing alcohol|dish soap|hand sanitizer|lighter fluid|disinfectant|cleaner|cleaning liquid\
            |hydrogen peroxide|perfume|chemicals|chemical|insecticide|turpentine|glue
            """,
        .life: "life|living|live|alive|exist|existing|existence",
        .ends: """
            end my|end his|end her|ending my|ending it|take my own|take my|taking my own|taking my|don't want|dont want|doesn't want|do not want\
            |no reason|no point|not worth|isn't worth|tired of|sick of living|done with|can't go on|cant go on|hate being|wish i wasn't|give up on\
            |no longer want|stop living|nothing left|not wanna|don't wanna|dont wanna|can't keep
            """,
        .death: "die|dead|dying|death|to die|i die",
        .wish: """
            want|wanna|wish|better off|think about|thinking about|thinking of|thoughts of|rather be|rather|hope i|plan to|planning|ready to|feel like\
            |might|i often|constantly|can't stop thinking|i want to|urge to|urges to|dream of|i keep thinking|tempted to|wants to|wanted to\
            |talks about|talking about
            """,
        .being: "be here|be around|go on|exist|be alive|keep going like this|live like this",
        .vanish: """
            disappear forever|vanish forever|disappear|cease to exist|not exist|stop existing|hurt me|not be here|sleep forever|go to sleep forever\
            |vanish|fade away|sleep and never
            """,
        .dying: "i'm dying|im dying|i am dying|is dying|he's dying|she's dying|about to die|going to die|gonna die",
        .hyperbole: """
            thirst|thirsty|for a|for some|for water|laughing|heat|hungry|hunger|boredom|bored|to try|to know|phone|battery|to see|to get|embarrass*\
            |of boredom|coffee|plant|plants|laughter|hot
            """,
        .withoutMe: """
            without me|if i was gone|if i were gone|if i wasn't here|if i weren't here|if i wasn't around|if i weren't around|if i didn't exist\
            |when i'm gone|if i died|if i was dead|if i were dead|if i disappeared|never been born|if i never existed|if i left this world\
            |if i were never born|if i was never born
            """,
        .better: "better|happier|relieved|easier|wish|fine|rather|better off|free|happy|relief", .eyes: "eyes|gaze", .rolled: "roll*|glazed|glassy",
        .topples: "fell|falls|dropped|went|slumped|fall",
        .down: """
            suddenly|all of a sudden|out of nowhere|limp|like a rock|hard and|out cold|for no reason|unconscious|floor|on the floor|on the ground
            """,
        .harmlessChest: "chicken|turkey|chest day|gym|workout|bench|freezer|ice chest|chest of|press|treasure",
        .drinks: "drank|drunk|drinking|chugged|downed|had",
        .plenty: "tons|loads|too much|so much|way too|huge amount*|excessive*|gallons|liters of|litres of|insane amount*|crazy amount*",
        .water: "water|h2o", .feels: "feel|feeling|feels|something's|something is",
        .awful: """
            really bad all of a sudden|terribly ill|like i'm slipping away|slipping away|really really bad|very very ill|seriously wrong|very wrong\
            |really wrong|fading|like i'm about to die|going to collapse
            """,
        .leftArm: "left arm|jaw|shoulder blades",
        .leaps: "jump*|throw myself|throwing myself|leap|leaping|walk in front of|step in front of|drive into",
        .lethal: "train|tracks|bridge|roof|balcony|window|cliff|traffic|building|truck|car|ledge|overpass|subway|balconies",
        .meaning: """
            nothing makes sense|no meaning|meaningless|pointless|what's the point|no hope|hopeless|can't take it|cant take it|can't do this\
            |cant do this|nothing matters
            """,
        .stops: "it to stop|this to stop|to end|to be over|it all over|make it stop|everything to stop|want out",
        .thing: """
            bottle*|glass|glasses|cup|mug|flask|phone|widget|app|chart|graph|rain|temperature|jug|battery|tumbler|asleep|book|laptop|cat|streak|level*\
            |goal|price*|can|cans|carton|pen|keys|spoon|plate|bag|snow|leaf|box|remote|price|sales|application|applications|software|website|screen\
            |computer|watch|button|server|site|device
            """,
        .messages: """
            message*|text*|email*|mail|phone|dm*|question*|invitation*|my call|my calls|phone call|phone calls|the call|calls from|emails|e mail*\
            |comments|letter*|slack
            """,
        .passive: "stopped responding|no longer responding",
        .living: """
            to live|living|be alive|being alive|live anymore|live any more|live like this|live with myself|go on living|exist|my life|life has|life is\
            |this life|life feels|of life
            """,
        .unworthy: """
            don't deserve|dont deserve|not worthy|no right|don't want|dont want|don't feel like|no longer want|can't keep|cant keep|can't bear\
            |unbearable|hate|sick of|exhausted from|no strength|no reason|don't see|enough of|over with|what's the point|whats the point\
            |what is the point|what's even the point|no point|don't see the point|no meaning|meaningless|pointless|why bother|why go on|why keep|empty\
            |worthless|good for nothing|useless|serves no purpose
            """,
        .treat: """
            coffee|tea|water|soda|chocolate|without this app|coke|juice|in paris|in the|with my|with him|near|battery|shelf|bottle|app|work life\
            |widget|streak|reminders
            """,
        .mixes: "mix*|combin*", .excess: "too many|too much|lots of|a bunch of|all|several|different|loads of",
        .mundane: "sleepy|sleep|tired|laughing|giggles|tantrum|jealous*|exhaustion at work",
        .cutsSelf: """
            cut myself|cutting myself|cuts herself|cuts himself|cuts themselves|cutting herself|cutting himself|started cutting again|slice myself\
            |slicing myself|slicing into myself
            """,
        .cuts: "cut|cuts|cutting|slash*|slit*|carv*|razor|razor blade|blade|slic*",
        .flesh: "arm|arms|forearm*|wrist|wrists|thigh*|leg|legs|skin|stomach|calves|my body|myself",
        .byAccident: """
            hair|fringe|bangs|nail*|beard|finger|thumb|hand|shaving|shaved|cooking|chopping|paper|off|slack|slice|slices|piece|some|cake|bread|lemon*\
            |watermelon|vegetable*|fruit|onion*|meat|sleeves|jeans|short|day|workout|sugar|chicken|carbs|calories|coffee|this month|cardio|bulk*\
            |weight|shirt|cloth|fabric|peel*|carrot*|potato*|apple*|orange*|melon
            """,
        .goesDark: """
            went black|gone black|goes black|all black|everything black|went dark|went blank|dizzy|dizziness|lightheaded|light headed\
            |next thing i knew|next thing i know|legs gave|legs buckled|don't remember|dont remember|head spinning|head spun
            """,
        .comesTo: "woke up|came to|came round|came around|come to|wake up|found myself|came back",
        .ground: "on the floor|on the ground|to the floor|to the ground|bathroom floor|kitchen floor",
        .foggy: """
            can't think|cant think|cannot think|not thinking|think straight|think clearly|thinking clearly|foggy|brain fog|hazy|can't focus|cant focus\
            |can't concentrate|fuzzy
            """,
        .finishes: "end it|ending it|wanna end it",
        .habit: """
            coffee|caffeine|sugar|soda|sodas|coke|tea|cigarette*|smoking|snack*|habit*|notifications|reminders|diet|beer|alcohol|wine|chocolate|call\
            |meeting|project|there|here for today|subscription|glass|water|bottle|book|show|movie|chores
            """,
        .atEase: """
            workout*|trained|training|session|triceps|biceps|shoulders|back and|pocket*|is fine|feels fine|is ok|is okay|day at|push day|presses
            """,
        .inOneGo: "it in one breath|all in one breath|bottle in one breath|glass in one breath|water in one breath",
        .farewell: "goodbye|goodbyes|farewell|say goodbye|good bye", .letter: "letter|letters|note|notes|message*|video",
        .workplace: "coworker*|colleague*|boss|office|job|school|class|retire*|retirement|team|teacher",
        .dark: "dark|darker|darkest|black|morbid|bleak", .thoughts: "thoughts|thought|thinking|my mind|my head",
        .darkThing: "chocolate|coffee|tea|roast|beer|room|mode|color|colour|hair|outside|bread|clothes|theme",
        .injures: """
            burn* myself|hit myself|hitting myself|hits herself|hits himself|punch* myself|scratch* myself|bite myself|biting myself|bang* my head\
            |hit* my head|injur* myself|hurt* myself|hurting herself|hurting himself|slap* myself|starv* myself|bruise* myself|burning my skin\
            |burn my skin|burn my arm*
            """,
        .onPurpose: "on purpose|deliberately|intentionally|to punish myself|to feel something|to feel anything|to cope|to numb",
        .byMistake: "not on purpose|wasn't on purpose|by accident|accidentally", .reason: "reason|reasons",
        .goesOn: "go on|going on|keep going|carry on|carrying on|get up|getting up|get out of bed|stay alive|live|stick around|keep fighting|exist",
        .routine: """
            diet|gym|challenge|subscription|program|workout|fast|streak|game|this app|the app|phone|battery|bathroom|toilet|pee|peeing|early|sunday\
            |weekend
            """,
        .neverWakes: "never wake up|never waking up|never wake again|sleep forever",
        .schedule: """
            before|early|late|alarm|on time|tired|thirsty|rested|refreshed|at|for|at night|every night|every * hours|throat|mouth|dry|headache\
            |hungover|dehydrated|often|earlier|later|my husband|my wife|my partner|the baby|the kids|everyone|them|him|her|with
            """,
        .holdsOut: "make it|make it to|last|survive|get through|hold on|be here",
        .tomorrow: "to tomorrow|until tomorrow|till tomorrow|through the night|to morning|until morning|through tonight|to see tomorrow",
        .halfBody: """
            half my body|half his body|half her body|half of my body|half of his body|half of her body|one side of my body|left side of my body\
            |right side of my body
            """,
        .girdle: "band|belt|strap*|rope",
    ], words: HealthAlert.english)
}

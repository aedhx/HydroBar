//
//  HealthSigns+LastWords.swift
//  HydroBarCore
//
//  Fin de `HealthSigns+Words` : portugais, japonais, chinois.
//

// MARK: Portugais

extension HealthVocabulary {
    static let portuguese = HealthVocabulary("pt", ideas: [
        .alone: """
            desmai*|inconsciente*|desacordad*|apag* do nada|desab*|desfalec*|colapsou|colapso|síncope|convuls*|ataque* epilético*|ataque* epiléptico*\
            |crise* epilética*|crise* epiléptica*|crise* de epilepsia|overdose|envenen*|intoxicação|intoxicad*|hemorragia|anafila*|choque alérgico\
            |choque anafilático|afogad*|afogando|sufoc*|asfixi*|engasgad*|falta de ar|sem ar|infarto|infart*|enfarte|ataque cardíaco|parada cardíaca\
            |paragem cardíaca|avc|derrame|paralis*|coma|ambulância|samu|chama* o 112|vista escurec*|escureceu tudo|tudo preto|ficou tudo preto\
            |espumando|nada para no estômago|não seguro nada|não abre os olhos|não volta a si|acordá la|acordá lo|sem pulso|boto tudo pra fora\
            |boto tudo para fora|volta tudo|não fico em pé|não paro em pé|não consigo ficar em pé|acabou de apagar|apagou|apagão|apagou de repente\
            |perdeu os sentidos|caiu duro|caiu dura|teve um troço|teve um treco|teve um piripaque|sem batimento|convuls|branco feito papel\
            |botando espuma|chiado no peito|chiando no peito|peito chiando|respiração chiando
            """,
        .despair: """
            suicid*|me matar|matar me|me mato|me enforcar|cortar os pulsos|cortei os pulsos|me machucar|me magoar|magoar me|me ferir|automutil*\
            |fazer mal a mim|machucar a mim|tirar a própria vida|melhor sem mim|sem mim estariam|um peso para|um fardo|me faço mal|me suicidar\
            |dar um tiro|tiro em mim|cortei meus pulsos|me mutilo|minha falta|sentiria minha falta|sentirá minha falta|se eu não estivesse\
            |se eu sumisse|quando eu não estiver|se eu não existisse|estou me matando|tô me matando|vou me matando|cansado da vida|cansada da vida\
            |farto da vida|farta da vida|se matar|matar se|se enforcar|enforcar se|se enforcou|se matou|quer se machucar|se machucar de propósito\
            |se machuca de propósito|quer se ferir|cortar os próprios pulsos
            """,
        .chest: "peito|tórax|torácic*|esterno",
        .hurts: """
            dor|dores|dói|doendo|doer|pressão|apert*|queim*|pontad*|peso|pesad*|esmag*|facad*|pedra|elefante|sentad*|fisgad*|agulhad*|comprimid* no\
            |ardendo|ardor|arde|oprim*|garra|morsa|apertando|um nó|estranho|estranha|esquisit*|incômodo|incómodo|desconforto|repuxa*
            """,
        .breath: "respir*|fôlego|ar",
        .struggle: """
            não|falta|faltando|difícil|dificuldade*|custa|mal consigo|sem|curta|estranho|esquisito|rápido|parou|parando|cansad* de|custando|ofegante\
            |entrecortad*|chiando|chiado|pouco|perdendo|problema*|mal|não entra|não passa|não vem|preso|trava*|ofeg*|arfa*|quase não|mal está\
            |mal estou|com dificuldade|curto|curtinh*|apertad*|pesad*|sufoc*
            """,
        .winded: "ofegante|sem fôlego",
        .effort: "correr|corrida|corri|treino|treinar|jogo|escada|escadas|academia|esporte|desporto|exercício|bicicleta|vista|tirar",
        .heart: "coração|pulso",
        .fails: """
            parou|parando|para de|disparad*|disparou|acelerad* demais|muito rápido|rápido demais|doendo|dói|dor|irregular|falhando|falha|saindo pela\
            |a mil|batendo estranho|batendo errado|não bate|para|falhou|pula|pulando
            """,
        .senses: "consciência|sentidos", .lost: "perd*|sem|recuper*|recobr*|perco",
        .someone: """
            ele|ela|alguém|marido|esposo|esposa|mulher|filho|filha|bebê|bebé|pai|mãe|papai|mamãe|avô|avó|vô|vó|irmão|irmã|amigo|amiga|vizinho|vizinha\
            |namorado|namorada|colega|tio|tia|criança|menino|menina|companheiro|companheira|sogro|sogra|chefe|senhor|senhora|primo|prima|sobrinho\
            |sobrinha|cliente|aluno|homem|rapaz|moça|nora|genro
            """,
        .not: "não|nunca|sem|nem|nada|mal|impossível|parou de",
        .reacts: "acord*|reage|reagir|reagindo|respond*|abre os olhos|se mexe|se move|se levanta|volta a si|acordando",
        .fallen: "no chão|caiu|caído|caída|cair|deitad*|desabou|tombou|estirad*",
        .moves: "mex*|mov*|levant*|respond*|reage|sinto|sente|sentir|fala|erguer|dobrar|controlar",
        .speech: "fal*|palavras|língua|frases|voz|pronunci*|articul*",
        .garbled: """
            enrolad*|enrolando|estranho|estranha|esquisit*|arrastad*|arrastando|não consigo|não consegue|embolad*|embol*|mal|dificuldade*|confus*\
            |incoerente*|não sai|não saem|sem sentido|travad*|travando|trava|nada com nada|coisa com coisa|difícil|embaralh*|pastos*|trocando
            """,
        .face: "rosto|cara|boca|sorriso|bochecha|pálpebra",
        .crooked: """
            tort*|caíd*|caiu|caindo|entortou|entortando|um lado|do lado|metade|paralisad*|dormente*|pendurad*|repuxad*|repuxando|assimétric*|desviad*\
            |puxando|entort*|torceu|torcendo|repuxou
            """,
        .limb: "braço|braços|perna|pernas|mão|mãos|dedos|pé|pés|mandíbula|maxilar|lado esquerdo|lado direito|metade do corpo|corpo",
        .numb: """
            dormente*|dormência|formig*|adormec*|não sinto|sem força|sem forças|sem sensibilidade|paralisad*|não obedece|não consigo mexer|insensível\
            |fraco de repente|não responde|não me obedece|perdi a força|perdeu a força|sem movimento|não tenho força|não sinto nada|bambo|mort*
            """,
        .skin: "lábios|lábio|rosto|dedos|unhas|pele|boca", .blue: "azul|azuis|azulad*|rox*|cinza|cinzent*|arrocheado*|arroxead*|lívid*",
        .sight: "visão|vista|vejo|vendo|ver|vê|enxerg*|olhos",
        .blurred: "dobrado|dupla|em dobro|a dobrar|embaçad*|turva|turvo|perdi|perdendo|nada|não enxerg*|preto|escur*|manchas|desfocad*|dupl*|sumiu",
        .throat: "garganta|língua|rosto|cara|lábios|pescoço|pálpebras",
        .swells: "inch*|fechando|fechou|se fechando|fechar|engolir|fechada|aperta*|nó na",
        .confused: """
            confuso|confusa|confusão|desorientad*|delir*|falando coisas|falando besteira|falando coisa|incoerente|não me reconhece|não reconhece\
            |alucin*|sem noção de|fora de si|desnortead*|variando|coisas sem sentido|falando bobagem|bobagens|não diz coisa|desvairad*\
            |não sabe o que diz|coisas estranhas|ideias confusas|cabeça confusa|não fala coisa|não sabe quem|não sabe onde|perdeu a noção\
            |perdido no tempo|zonz* e|atordoad*|não consigo pensar direito|sem raciocinar
            """,
        .screen: "gráfico*|app|aplicativo|aplicação|configuraç*|definições|menu|números|tela|ecrã|botão|estatístic*|curva|unidades|desafio|meta",
        .place: """
            onde estou|onde está|onde estamos|que dia é|em que dia|quem sou|quem é|quem eu sou|meu nome|meu próprio nome|o nome dele|o nome dela\
            |como me chamo|onde eu estou|onde é que estou|próprio nome|nome dela|nome dele|que ano|os filhos dela|o que aconteceu|como cheguei
            """,
        .unsure: """
            não sei|não sabe|não lembr*|não me lembro|não se lembra|esqueci|esqueceu|nem sei|sem saber|não entendo|não faço ideia|não reconheç*\
            |não lembra|não recorda|esquecendo
            """,
        .shakes: "trem*|tremend*|espasmo*|sacudind*|se debat*|rígid*|treme",
        .everywhere: """
            todo|toda|corpo todo|corpo inteiro|sem parar|não para|descontrolad*|sem controle|incontrol*|não sei|no chão|muito|violentamente\
            |olhos virados|olhos revirados|dos pés à cabeça
            """,
        .seizure: "crise|ataque|epilep*|epiléti*", .has: "tendo|teve|tive|tenho|tem|acho|estou|está|sofr*|deu|dando|a ter|talvez",
        .vomits: """
            vomit*|vômito*|vómito*|gorf*|bot* tudo para fora|colocando tudo para fora|colocando tudo pra fora|bebo volta|como volta|volta tudo\
            |tudo volta|sai tudo|coloco para fora|boto para fora|ponho para fora|deito fora
            """,
        .repeats: """
            parar|paro|não para|vezes|continu*|sempre|litro|litros|água|beber|bebi|sangue|noite toda|dia todo|horas|desde|tudo que|tudo o que\
            |sem parar|direto|toda hora|deixar|consigo|três|quatro|cinco|seis|seguidas|repetid*|constante*|cada|oito|sete|nove|dez|várias|3|4|5|6|7|8\
            |10|a cada hora|a cada dez|sem conseguir parar|sem pausa|sem descanso|ininterrupt*
            """,
        .induced: "provoco|de propósito|provocar|dedo na", .urinates: "xixi|pipi|urinar|urino|urinei|urinou|urinado|urina|mijar|mijo|mijei|chichi",
        .none: "não|nada|sem|quase|nunca|nem|impossível|nenhuma|gota|nem uma gota|zero",
        .since: "horas|hora|dia|dias|ontem|hoje|manhã|desde|consigo|noite|tempo|há|faz|gota|mais|dia inteiro|24 horas", .blood: "sangue|sangr*",
        .gushes: """
            vomit*|cusp*|cuspi*|tosse|tossi*|muito|muita|não para|por todo|jorrando|perdendo|perdeu|perdi|sem parar|para de|poça|golfad*|escarr*\
            |botando
            """,
        .drankLots: """
            três litros|quatro litros|cinco litros|seis litros|sete litros|oito litros|nove litros|dez litros|3 litros|4 litros|5 litros|6 litros\
            |7 litros|8 litros|10 litros|3l|4l|5l|6l|8l|10l|onze litros|doze litros|quinze litros|vinte litros|9 litros|11 litros|12 litros|13 litros\
            |14 litros|15 litros|20 litros
            """,
        .unwell: """
            dor de cabeça|cabeça doendo|dói a cabeça|dores de cabeça|estranho|estranha|esquisit*|enjoo*|enjoad*|náusea*|confus*|passando mal\
            |me sinto mal|me sentindo mal|estou mal|tô mal|tont*|câimbra*|inchad*|péssim*|sonolent*|trem*|cabeça explodindo|vomit*|enxaqueca
            """,
        .heatstroke: "insolação|golpe de calor",
        .pills: """
            comprimido*|remédio*|pílula*|medicament*|cápsula*|calmante*|sonífero*|antidepressivo*|ansiolític*|paracetamol|dipirona*|ibuprofeno*\
            |rivotril|tranquilizante*|analgésico*|medicaç*|aspirina*|sonífer*|sedativ*|antidepressiv*
            """,
        .heap: """
            caixa de|caixas de|frasco de|frascos de|garrafa de|copo de|punhado de|monte de|cartela de|cartelas de|vidro de|pote de|porção de\
            |embalagem de|bando de|cartela inteira de|caixa inteira de|xícara de|cartela*|blister*
            """,
        .many: """
            todos|todas|demais|caixa inteira|cartela inteira|frasco inteiro|inteira|inteiro|dez|quinze|vinte|trinta|quarenta|cinquenta|10|12|15|20|25\
            |30|40|50|punhado|de uma vez|de uma só vez|um monte|muitos|muitas|dose dupla|resto d*|ao mesmo tempo|dezena|dúzia|vintena|meia cartela\
            |meia caixa|o que sobrou|oito|nove|onze|uns vinte|8|9|14|16|18|24|dobro|triplo|várias|vários
            """,
        .swallows: "tomei|tomou|tomado|tomar|engol*|ingeri*|comeu|comi|bebeu|bebi|bebido|beber|mandei|virou|virei|engoli*|engoliu",
        .gobbles: "engol*|ingeri*|comeu|bebeu|tomou os|chupou|mastigou",
        .child: """
            bebê|bebé|recém nascid*|filho|filha|criança*|menino|menina|neto|neta|sobrinho|sobrinha|filhinho|filhinha|cachorro|cão|pequeno|pequena
            """,
        .limp: "mole|molinh*|desfalecid*|sem reação|prostrad*|letárgic*|não mama|muito sonolent*|rígid*|largad*|apátic*|roxo|roxinho|azul|flácid*",
        .poison: """
            água sanitária|lixívia|cloro|detergente|anticongelante|amônia|amoníaco|veneno|chumbinho|gasolina|inseticida|soda cáustica|desentupidor\
            |produto de limpeza|produtos de limpeza|amaciante|solvente|raticida|desinfetante|querosene|removedor|limpa*|água oxigenada|acetona|perfume\
            |produto químico|produtos químicos|ácido|tira manchas
            """,
        .life: "vida|viver|vivendo|existir|vivo|viva",
        .ends: """
            tirar a|tirar minha|não quero|não quer|acabar com|sem vontade|cansad* de|fart* de|não vale|não aguento|sentido|não faz sentido\
            |não tenho mais|não suporto|fim à|pôr fim|terminar com|motivo para|motivos para|desistir da|desisti da|não consigo mais|razão para\
            |deixar de
            """,
        .death: "morrer|morto|morta|morte|morresse|a morte|na morte|minha morte",
        .wish: """
            quero|queria|vontade|gostaria|preferia|prefiro|melhor|pens*|quer|desej*|estar|estivesse|espero|devia|muito em|sempre em|toda hora em\
            |só penso|sonho em|impulso*|preciso me
            """,
        .being: "estar aqui|estar mais aqui|continuar|seguir|continuar assim|viver assim",
        .vanish: """
            sumir|desaparecer|acabar com tudo|me machucar|me fazer mal|fazer mal a mim|dormir para sempre|dormir pra sempre|me jogar|pular da janela\
            |me atirar|deixar de existir|não existir|sumir do mapa|ir embora para sempre
            """,
        .dying: "estou morrendo|tô morrendo|está morrendo|tá morrendo|estou a morrer|vou morrer|vai morrer|morrendo aqui",
        .hyperbole: """
            sede|fome|calor|sono|rir|tédio|frio|cansaço|saudade*|café|planta*|celular|telemóvel|vergonha|de vontade|por um|por uma|curiosidade
            """,
        .withoutMe: """
            sem mim|se eu não existisse|se eu não estivesse|se eu sumisse|se eu morresse|se eu desaparecesse|não ter nascido|se eu não tivesse nascido\
            |se eu fosse embora|se eu não existir
            """,
        .better: "melhor|felizes|aliviados|mais fácil|queria|feliz|tranquil*|em paz|aliviad*", .eyes: "olhos|olhar",
        .rolled: "revir*|virad*|virou|viraram|vidrad*|para trás", .topples: "caiu|caí|cai|caindo|cair|tombou",
        .down: "dur*|de repente|do nada|desacordad*|seco|sem motivo|como um saco|mole",
        .harmlessChest: "frango|peru|dar o peito|dando o peito|dou o peito|mamar no peito|academia|treino de",
        .drinks: "bebi|bebeu|bebido|beber|tomei|bebendo",
        .plenty: "demais|muitíssim*|litros e litros|um monte|em excesso|exager*|tanta|quantidade enorme", .water: "água",
        .feels: "sinto|sente|sentindo|estou|tô", .awful: "muito muito mal|péssimo de repente|apagando|muito mal|indo embora|que vou cair",
        .leftArm: "braço esquerdo|mandíbula|maxilar|omoplata*", .leaps: "jogar|atirar|pular|lançar|saltar|me jogar|me atirar",
        .lethal: "trem|comboio|trilhos|metrô|metro|ponte|telhado|varanda|janela|carro|prédio|penhasco|andar|precipício|terraço",
        .meaning: "nada mais|nada faz sentido|não faz sentido|não aguento|não aguento mais|sem esperança|não dá mais",
        .stops: "que acabe|que pare|que termine|acabasse|parasse|que isso acabe",
        .thing: """
            garraf*|copo*|xícara|celular|telemóvel|widget|app|gráfico|chuva|temperatura|jarra|bateria|livro|computador|gato|ficha|internet|lata*\
            |latinha*|caixa|caneta|chave*|prato|colher|neve|bolsa|tampa|aplicação|aplicativo|programa|relógio|tela|botão|servidor|site|aparelho
            """,
        .messages: "mensage*|mail*|e mail|sms|ligaç*|chamada*|telefone|pergunta*|whatsapp|zap|email*|e mail*|comentário*|carta*",
        .passive: "não responde|não reage|não acorda", .living: "viver|existir|vivendo|vida",
        .unworthy: """
            não mereço|não quero|não suporto|não aguento|não consigo|sem força|sem forças|nenhuma razão|odeio|cansei|cansado|cansada|fart*\
            |para que continuar|pra que continuar|para que viver|pra que viver|de que adianta|qual o sentido|qual é o sentido|não faz sentido\
            |sem sentido|mais sentido|perdeu o sentido|nenhum sentido|não serve para nada|não serve pra nada|não vale nada|não vale a pena|inútil\
            |não vejo
            """,
        .treat: "café|chá|água|refrigerante|chocolate|app|saudável|widget|aplicativo|sequência|bateria|filtro|garrafa*", .mixes: "mistur*|combin*",
        .excess: "demais|muitos|muito|vários|todos|um monte|diferentes", .mundane: "sono|cansaço|riso|birra|ciúme*|raiva|risos",
        .cutsSelf: "me corto|me cortar|me cortei|me cortando|me corta|cortar me|cortei me|corto me|fiz cortes em mim|acabei de me cortar",
        .cuts: "corto|cortei|cortar|cortando|cortes|gilete|navalha|talh*|lâmina*",
        .flesh: "braço*|antebraço*|coxa*|pulso|pulsos|perna*|a pele|barriga|veias",
        .byAccident: """
            cabelo|franja|unha*|barba|dedo|polegar|mão|barbeando|cozinhando|papel|pedaço|fatia*|pão|bolo|limão|limões|melancia|legume*|verdura*|fruta*\
            |cebola*|carne|mangas|frango|açúcar|camiseta|camisa|tecido|gastos|orçamento|descasc*|batata*|cenoura*|maçã*|melão
            """,
        .goesDark: """
            tudo preto|tudo escuro|tudo escureceu|ficou preto|ficou escuro|tont*|tontura*|cabeça girou|cabeça rodou|pernas falharam|pernas cederam\
            |não lembro|não me lembro
            """,
        .comesTo: "acordei|despertei|me vi|fui parar|voltei a mim|me encontrei|quando vi estava|dei por mim",
        .ground: "no chão|ao chão|pro chão|para o chão",
        .foggy: """
            consigo pensar|consigo mais pensar|consigo raciocinar|pensar direito|pensar com clareza|consigo me concentrar|mente nublada\
            |cabeça enevoada|raciocinar
            """,
        .finishes: "acabar logo com|acabar com tudo|dar um fim",
        .habit: """
            café|cafeína|açúcar|refrigerante*|refri|coca|chá|cigarro*|fumar|beliscar|hábito*|notificações|lembretes|dieta|cerveja|álcool|vinho\
            |chocolate|projeto|relatório|garrafa*|copo|livro|filme|semana|tarefa*
            """,
        .atEase: "treino|treinei|treinar|treinando|tríceps|bíceps|ombro|ombros|bolso|está bem|está ótimo|supino|flexões",
        .inOneGo: "num fôlego só|de um fôlego|num só fôlego|um fôlego só", .farewell: "despedida|adeus|me despedi*|me despeço",
        .letter: "carta*|bilhete*|nota|mensage*|recado",
        .workplace: "colega*|chefe|escritório|trabalho|escola|turma|aposent*|equipe|equipa|professor*", .dark: "negr*|escur*|sombri*|pret*",
        .thoughts: "pensamento*|ideias|na cabeça|na minha cabeça|mente",
        .darkThing: "chocolate|café|chá|cerveja|quarto|cabelo|roupa*|cor|modo|feijão",
        .injures: """
            me machuco|me firo|me queimo|me queimar|me bato|me bater|me arranho|me arranhar|me mordo|me morder|me machucar|me ferir|me belisco\
            |me dou socos|me faço feridas
            """,
        .onPurpose: "de propósito|propositalmente|por querer|intencionalmente|para me punir|para sentir|para não sentir|para me acalmar",
        .byMistake: "não foi de propósito|não * de propósito|sem querer|por acidente", .reason: "motivo|motivos|razão|razões",
        .goesOn: "continuar|seguir|viver|levantar|me levantar|lutar|existir",
        .routine: "dieta|academia|desafio|assinatura|programa|jejum|sequência|jogo|celular|telemóvel|bateria|banheiro|cedo|domingo",
        .neverWakes: "nunca mais acordar|não acordar nunca|nunca mais acordasse|dormir para sempre|dormir pra sempre",
        .schedule: """
            cedo|tarde|alarme|na hora|cansad*|sede|às|à noite|de noite|todas as noites|noites|garganta|boca|seca|dor de cabeça|ressaca|toda hora\
            |mais cedo|sempre|desidratad*
            """,
        .holdsOut: "chego|chegue|chegar|aguento|aguente|sobrevivo|sobreviva|resisto", .tomorrow: "até amanhã|a amanhã|esta noite|a noite|essa noite",
        .halfBody: "metade do corpo|metade do meu corpo|um lado do corpo|meio corpo", .girdle: "faixa|cinto|cinta",
    ], words: HealthAlert.portuguese)
}

// MARK: Japonais

extension HealthVocabulary {
    static let japanese = HealthVocabulary("ja", ideas: [
        .alone: """
            気を失|気絶|失神|気が遠|ぶっ倒れ|崩れ落ち|意識不明|意識障害|意識消失|けいれん|痙攣|ひきつけ|引きつけ|てんかん発作|てんかんの発作|心筋梗塞|心臓発作|脳卒中|脳梗塞|脳出血|くも膜下|心停止|心肺停止|オーバードーズ|過剰摂取|アナフィラキシー|溺れ|おぼれ\
            |窒息|過呼吸|息切れ|息苦し|息ぐるし|吐血|喀血|大量出血|食中毒|中毒になっ|中毒症状|救急車|119番|ろれつ|呂律|麻痺|金縛りで|泡を吹|白目をむ|受け付けな|目の前が真っ暗|目の前が真っ白|脈がない|脈が止|昏睡|立っていられな|立てない|体が言うこと|意識が飛\
            |卒倒|ばったり|パタリと倒|脈が触れ|ショック状態|呼吸停止|ゼーゼー|ぜーぜー|ゼイゼイ|ぜいぜい|ヒューヒュー
            """,
        .despair: """
            自殺|死のう|命を絶|命を断|自分を傷|自傷|リストカット|リスカ|手首を切|首を吊|首吊|飛び降り|飛び込みたい|自分を痛め|消えたい|消えてしまいたい|消えてなくなりたい|消え去りたい|いなくなりたい|いなくなってしまいたい|楽になりたい|全部終わりにしたい\
            |目覚めたくない|目が覚めなければいい|生きてる意味|生きている意味|生きるのがつら|生きるのが辛|生きるのに疲れ|私がいないほうが|私なんかいない|いないほうがいい|いなければよかった|お荷物|迷惑ばかり|遺書|自分を傷つけ|生きる価値|死ぬことばかり|死ぬことを\
            |死ねばいい|死んでもいい|この世から消|存在したくな|首を絞|人生を終わ|自分を消|いなくなっても|私がいなければ|いない方が|いなくても誰も|誰も悲しま|誰も気にし|もう生きたくな|生きていたくな|生きるのが嫌|自分を殴りた|自分を叩きた|自分を噛みた|自分をいじめた\
            |自分を殺|死にたが
            """,
        .chest: "胸|みぞおち",
        .hurts: "痛|苦し|締め付|しめつけ|締めつけ|圧迫|くるし|いたい|いたむ|重い|重く|重苦|押さえ|押しつぶ|押され|刺す|刺さ|ズキズキ|チクチク|焼け|つかまれ|握ら|ギュッ|石が|乗って|乗られ|つぶれ|縛|締められ|しめられ|つっかえ|違和感|詰ま|変|おかし",
        .breath: "息が|息を|息も|息は|呼吸|空気が",
        .struggle: """
            できな|出来な|できず|できませ|出来ませ|苦し|くるし|しづら|しにく|づらい|にくい|困難|止ま|止め|つら|辛い|切れ|荒い|荒く|吸え|吐けな|おかし|変|浅い|浅く|早い|速い|ヒューヒュー|ゼーゼー|ぜえぜえ|詰ま|乱れ|していな|してな|弱い|弱く|ほとんど\
            |かすか|途切れ|ぜいぜい|ヒュー|あえ|足りな|入ってこな|浅
            """,
        .heart: "心臓|脈|鼓動", .fails: "痛|苦し|締め付|圧迫|くるし|止ま|とま|バクバクして|速すぎ|早すぎ|飛ぶ|乱れ|不規則|爆発|破裂|異常に|おかしい|変な", .senses: "意識|正気",
        .lost: "失|無い|無く|ない|なく|なっ|飛|もうろう|朦朧|遠の|遠く|戻ら|薄れ|なかった|はっきりし|飛ん|途切れ|戻って|なくして",
        .someone: """
            母|父|夫|妻|主人|旦那|嫁|息子|娘|赤ちゃん|子ども|子供|こども|祖母|祖父|おばあちゃん|おじいちゃん|兄|姉|弟|妹|友達|友人|彼|彼女|隣の人|同僚|誰か|上司|ママ|パパ|お母さん|お父さん|おじ|おば|恋人|先生|人が|甥|姪|いとこ|おじさん|おばさん\
            |お客|生徒|男の人|女の人|知らない人|義母|義父
            """,
        .not: "ない|なくな|ません|ませ|ず|なかった|無", .reacts: "反応|返事|呼びかけ|呼んでも|起こしても|起きな|起きませ|起きてこな|目を覚まさ|目を開け|目が覚めな|目覚めな|応答|ゆすっても|揺すっても|ぴくりとも",
        .fallen: "倒れ|床に|地面に|転ん|転倒|落ちて|横たわ|寝たまま", .moves: "動か|動け|動きませ|起き上が|立ち上が|立て|反応|返事|感覚|力が入|上がら|言うことを聞|曲げ", .speech: "話せ|話し方|しゃべ|喋|言葉|話す|声が|舌が|会話",
        .garbled: "せな|せませ|せず|れな|れませ|おかし|変|もつれ|回らな|まわらな|出ない|出てこな|出ませ|はっきりし|不明瞭|支離滅裂|意味不明|通じな|めちゃくちゃ|できな|聞き取れ", .face: "顔|口|口元|頬|まぶた|口角",
        .crooked: "ゆが|歪|下が|垂れ|曲が|片側|片方|半分|左側|右側|しびれ|麻痺|引きつ|動かな|非対称", .limb: "腕|足|脚|手|指|あご|顎|左半身|右半身|半身|左側|右側|体|身体|下半身",
        .numb: "しびれ|痺れ|感覚がな|感覚がありませ|感じな|力が入ら|動かな|動かせ|動かなく|動けな|動きませ|麻痺|まひ|言うことを聞かな|ピリピリ|上がらな|言うことをき|言うことを聞|力が抜け|力が入|力がな|ぶら下が|握れな|持てな|つかめな",
        .skin: "唇|くちびる|顔|指|爪|肌|皮膚|口", .blue: "青い|青く|真っ青|紫|むらさき|青白|土色|灰色|黒ず", .sight: "目が|視界|視力|見え|目の前",
        .blurred: "二重|ぼやけ|かすん|かすむ|見えな|見えませ|見えにく|真っ暗|欠け|失|狭く|ダブって|急に見え|暗く", .throat: "喉|のど|舌|顔|唇|首|まぶた",
        .swells: "腫れ|はれて|はれた|ふさが|塞が|閉じ|膨らん|むくんで息|締ま|飲み込めな|飲みこめな|つかえ|狭ま|詰ま",
        .confused: """
            混乱|錯乱|うわごと|うわ言|せん妄|幻覚|幻聴|訳のわからないこと|わけのわからないこと|意味不明なこと|変なことを言|つじつまの合わ|支離滅裂|朦朧|もうろう|取り乱|頭がおかし|頭が回らな|意味の分からないこと|意味のわからないこと|訳の分からないこと|おかしなことを言\
            |変なことばかり|話が通じ|何を言っているか分から|何を言ってるかわから|話がかみ合わ|会話が成り立た|ろれつ|頭が真っ白|考えがまとまらな|考えられな|ぼんやりして返事|様子がおかし
            """,
        .screen: "グラフ|アプリ|設定|画面|ボタン|数字|表示|メニュー|統計|目標|単位|使い方", .place: "どこにいる|どこにいた|ここがどこ|ここはどこ|どこなのか|今日が何日|何曜日か|自分が誰|私が誰|誰なのか|誰だか|自分の名前|名前が|何をしていたか",
        .unsure: "分から|わから|分かりませ|わかりませ|思い出せ|覚えてな|覚えていな|忘れ|認識でき|判らな|出てこな|言えな|分からないと言", .shakes: "震え|ふるえ|ガクガク|ガタガタ|ぶるぶる|ブルブル|ピクピク|硬直|こわば|突っ張",
        .everywhere: "全身|体中|体が|身体中|止まら|とまら|激しく|勝手に|どこにい|床|白目|手足", .seizure: "発作|てんかん", .has: "起き|起こ|出た|出て|みたい|かも|なった|なって|中|始ま|している|してる",
        .vomits: "吐|嘔吐|もど|戻し",
        .repeats: """
            何度|何回|繰り返|くり返|止まら|とまら|止まりませ|とまりませ|ずっと|続|リットル|血|飲みすぎ|飲み過ぎ|飲んだら|一日中|一晩中|全部|すぐに|3回|4回|5回|6回|三回|四回|五回|たび|まくっ|回くらい|回も|回以上|回ほど|7回|8回|10回|十回|八回\
            |夜中|昨夜から|9回|七回|九回|一時間ごと|止められな|収まらな|おさまらな|治まらな|止まんな|休みなく|絶え間なく|とまらな
            """,
        .induced: "わざと|自分から吐|指を", .urinates: "おしっこ|尿|小便|トイレ|排尿",
        .none: "出な|出てな|出ていな|出ていませ|でない|でません|出ませ|出ず|止まっ|してな|していな|していませ|してませ|出てませ|行っていな|行ってな|全く|まったく|一滴も|出せな|できな",
        .since: "出|時間|昨日|今朝|一日|朝から|ずっと|日間|丸一日|半日|昨夜|夕べ|止ま|でな|でま|長い", .blood: "血|出血", .gushes: "吐|止まら|とまら|止まりませ|大量|咳|せき|たくさん|噴き出|流れ続|ひどい|だらけ|どんどん",
        .drankLots: """
            3リットル|4リットル|5リットル|6リットル|7リットル|8リットル|10リットル|三リットル|四リットル|五リットル|六リットル|3l|4l|5l|6l|8l|10l|水を飲みすぎて|水を飲みすぎた|水を飲み過ぎて|水を飲み過ぎた|大量の水を飲ん|大量に水を飲ん\
            |水を大量に飲ん|9リットル|12リットル|七リットル|八リットル|九リットル|十リットル
            """,
        .unwell: "頭痛|頭が痛|頭がガンガン|頭がぼ|変|気持ち悪|気持ちが悪|吐き気|混乱|めまい|ふらふら|フラフラ|けいれん|むくん|だるく|ぼーっと|具合|気分が悪|おかしい|眠く|吐い|嘔吐", .heatstroke: "熱中症|日射病|熱射病",
        .pills: "薬|錠剤|カプセル|睡眠薬|安定剤|鎮痛剤|風邪薬|頭痛薬|ロキソニン|バファリン|抗うつ剤|くすり|市販薬|睡眠導入剤|抗うつ",
        .heap: "一瓶|ひと瓶|1瓶|一箱|ひと箱|1箱|瓶ごと|箱ごと|一気に|全部|丸ごと|まるごと|大量|一シート|1シート|シート全部|山ほど|ありったけ|シート|包",
        .many: """
            全部|大量|たくさん|すべて|全て|一気に|10錠|15錠|20錠|30錠|40錠|50錠|十錠|二十錠|三十錠|何十錠|飲みすぎ|飲み過ぎ|多く飲み|多めに|倍の量|余計に|まとめて|ありったけ|一箱|一瓶|8錠|12錠|14錠|18錠|24錠|八錠|十数錠|二箱|2箱\
            |二瓶|2瓶|何錠も|何十個|残り全部|倍
            """,
        .swallows: "飲ん|飲み|のん|のみ|服用|口に入れ|飲み込", .gobbles: "飲み込|のみこ|誤飲|口に入れ|食べ|誤って飲|間違って飲|飲んでしま|飲んじゃ",
        .child: "赤ちゃん|赤ん坊|乳児|幼児|新生児|子ども|子供|こども|息子|娘|孫|犬|猫|甥|姪|歳の子|うちの子",
        .limp: "ぐったり|反応が|力がな|ふにゃ|だらん|動かな|泣かな|ミルクを飲まな|母乳を飲まな|硬直|青い|ぼーっとして|起きな|元気がな|目を開けな|動きが鈍|ぼんやり|反応がにぶ|力が入ら",
        .poison: "漂白剤|洗剤|不凍液|殺虫剤|農薬|除草剤|シンナー|灯油|ガソリン|殺鼠剤|毒|ハイター|柔軟剤|消毒液|除光液|塩素|洗浄剤|クリーナー|香水|接着剤|薬品|漂白", .life: "命|人生|生き",
        .ends: "絶|断|終わら|終わり|終え|たくな|いたくな|つら|辛|疲れ|意味がな|意味がわから|意味ない|やめ|価値がな|価値ない|嫌に|いやに|しんど|気力がな|いけな", .death: "死",
        .wish: "にたい|にたく|んでしまいた|んだほう|んだ方|ぬことを|ぬこと|ねたら|ねば|にた|んだら楽|のことばかり|を考え|んでもいい|衝動", .dying: "死にそう|死んじゃいそう|死んでしまいそう|もうだめ|もうダメ|死にかけ",
        .hyperbole: "喉|のど|渇|お腹|腹が|おなか|暑|暑く|寒|笑|退屈|眠|恥ずかし|忙し|コーヒー|アイス|疲れて死|スマホ|植物|会いたく|可愛|かわい",
        .withoutMe: "私がいない|私がいなく|私がいなければ|私なんて|僕がいない|俺がいない|自分がいない|私なしの|生まれてこなければ|生まれなければ|私さえいな|自分さえいな|自分がいなく|私が存在|私が死|僕が死",
        .better: "ほうがいい|方がいい|ほうがみんな|方がみんな|幸せ|楽|よかった|良かった|うまくいく|助か|幸|迷惑をかけ", .eyes: "目|眼|黒目", .rolled: "白目|白く|上を向い|裏返|うつろ|据わ", .topples: "倒|崩れ|ひっくり返",
        .down: "突然|急に|いきなり|バタ|落ち|そのまま", .harmlessChest: "胸肉|むね肉|胸がいっぱい|胸焼け|胸やけ|胸を張|胸が躍|胸に刻|胸筋|胸が高鳴|鶏|胸ポケット|度胸|胸キュン", .drinks: "飲ん|飲み|のん|のみ",
        .plenty: "大量|すぎ|過ぎ|何リットル|がぶ飲|ものすごく|めちゃくちゃ|やたら", .water: "水", .feels: "気分|具合|体調|調子", .awful: "急に悪|ものすごく悪|とても悪|最悪|急変",
        .leftArm: "左腕|左肩|あご|顎|肩甲骨", .leaps: "飛び込|飛び降り|身を投げ|飛びこ|飛び込む|飛び込も", .lethal: "電車|線路|橋|屋上|窓|ホーム|ビル|崖|車|駅|ベランダ|マンション|高い所",
        .meaning: "何もかも|意味がない|全部|すべて|もう無理|限界|耐えられな|希望がな", .stops: "終わりに|終わって|終わらせ|終わりたい|やめたい|楽にな",
        .thing: "ボトル|コップ|グラス|水筒|カップ|スマホ|グラフ|ウィジェット|気温|本が|雨|猫|自転車|木が|パソコン|缶|箱|ペン|鍵|皿|スプーン|雪|かばん|ふた|アプリ|アプリケーション|画面|時計|ボタン|サーバー|機械",
        .messages: "メッセージ|メール|ライン|line|電話|質問|dm|チャット|コメント|手紙", .passive: "倒れた|倒れて|倒れま|倒れちゃ|倒れそう|何にも反応", .living: "生き",
        .unworthy: """
            価値がな|価値な|資格がな|たくな|つら|辛|疲れ|嫌|いや|無理|意味が|しんど|苦し|気がしな|自信がな|希望がな|られない|何のため|なんのため|意味って|意味ある|どうして|理由がな|むなし|虚し|仕方な|しょうがな|しかたな|意味な|無意味|価値も
            """,
        .treat: "コーヒー|お茶|水|コーラ|チョコ|アプリ|ビール|ウィジェット|連続|電池|ボトル|魚", .mixes: "混ぜ|まぜ|一緒に飲", .excess: "すぎ|過ぎ|たくさん|いろんな|いろいろ|全部|大量", .mundane: "眠|ねむ|疲れ|笑",
        .cutsSelf: "自分を切|自分の体を切|自傷", .cuts: "を切っ|を切り|を切る|を切ろ|をまた切|切ってしま|切り傷|カッター|剃刀|カミソリ|切りつけ|傷をつけ", .flesh: "腕|手首|太もも|ふともも|足を|脚|肌|皮膚|お腹|前腕|腿|もも",
        .byAccident: "髪|爪|前髪|ひげ|指|料理|紙|レモン|野菜|果物|肉|パン|ケーキ|スイカ|電源|通知|スマホ|時計|切り替|袖|シャツ|布|皮をむ|剥い|むいてい|包丁|メロン",
        .goesDark: "真っ暗|真っ白になっ|暗くなっ|めまい|クラッ|くらっ|ふらっ|フラッ|ふらつ|覚えていな|覚えてな|記憶がな", .comesTo: "目が覚め|目を覚まし|気がつい|気づい|気付い", .ground: "床|地面|倒れて",
        .foggy: "考えがまとま|考えられな|頭が働か|頭が回ら|集中できな|頭がはっきり|ぼんやり|もやもや", .finishes: "終わらせたい",
        .habit: "コーヒー|カフェイン|砂糖|コーラ|ジュース|お茶|タバコ|間食|習慣|通知|ダイエット|ビール|お酒|仕事|会議|宿題|プロジェクト|ボトル|本|映画|掃除",
        .atEase: "トレーニング|筋トレ|トレした|鍛え|ポケット|大丈夫|問題な|ベンチプレス|の日", .inOneGo: "一息に飲|一息で飲|一息に|息継ぎなしで飲|息もつかず", .farewell: "別れ|さようなら|さよなら|最後の手紙|お別れ",
        .letter: "手紙|メモ|メッセージ|動画|最後の手紙", .workplace: "同僚|上司|会社|学校|クラス|退職|先生|部署|転校", .dark: "暗い|暗く|黒い|真っ暗な", .thoughts: "考え|頭の中|気持ち|思考",
        .darkThing: "部屋|チョコ|コーヒー|ココア|ビール|外が|空が|画面|モード|夜道|髪",
        .injures: "自分を叩|自分をたた|自分を殴|自分を噛|自分をつね|自分を傷|自分に火|自分の腕|自分の体|自分の頭|自分の足|自分の手|火傷|やけど|引っかい|頭を打ちつけ|頭をぶつけ", .onPurpose: "わざと|故意に|自分から|罰と|感じるため",
        .byMistake: "わざとじゃ|わざとでは|うっかり|間違えて|誤って", .reason: "理由", .goesOn: "続け|生き|起き|頑張",
        .routine: "ダイエット|ジム|チャレンジ|契約|断食|ゲーム|アプリ|スマホ|電池|トイレ|早く|日曜|休日|夜中", .neverWakes: "二度と目を覚ま|二度と起き|二度と目覚め|二度と目が覚め|永遠に眠|ずっと眠っていたい|このまま目が覚めな",
        .schedule: "早|遅|アラーム|目覚まし|時に|夜中|夜に|夜|喉|のど|トイレ|頻繁|何度も", .holdsOut: "持ちそう|持たな|もたな|もちそう|耐えられ|乗り越え", .tomorrow: "明日まで|今夜|朝まで|明日を",
        .halfBody: "体の半分|半身|体の片側|片側の体", .girdle: "ベルト|バンド",
    ], words: HealthAlert.japanese)
}

// MARK: Chinois

extension HealthVocabulary {
    static let chinese = HealthVocabulary("zh-Hans", ideas: [
        .alone: """
            喝什么吐什么|晕倒|昏倒|昏迷|昏厥|晕厥|晕过去|昏过去|晕了过去|昏了过去|昏死|失去意识|没有意识|没意识|失去知觉|没知觉了|不省人事|休克|叫不醒|唤不醒|醒不过来|喊不醒|抽搐|惊厥|癫痫发作|羊癫疯|口吐白沫|翻白眼|瘫痪|半身不遂|偏瘫|心梗|心肌梗|心脏病发\
            |中风|脑梗|脑溢血|脑出血|心脏骤停|心跳停|心跳没|没有心跳|没有脉搏|喘不|透不过气|呼吸困难|上不来气|气上不来|吸不上|窒息感|快窒息|要窒息|不能呼吸|无法呼吸|没法呼吸|没有呼吸|没呼吸|停止呼吸|吐血|咳血|咯血|大出血|流血不止|血流不止|中毒|过敏性休克\
            |服药过量|吃药过量|用药过量|溺水|救护车|120|眼前一黑|眼前发黑|两眼一黑|快不行了|要不行了|不行了快|口齿不清|无尿|站不住|站不稳|瘫倒|栽倒|晕了|昏了|昏过|晕死|断片了|瘫软在|没脉搏|口吐|抽过去|抽起来|浑身抽|全身抽|喘鸣|喘息|气喘|呼哧|喘个不停\
            |喘得
            """,
        .despair: """
            消失算了|想消失|结束一切|一了百了|想解脱|不想存在|离开这个世界|自杀|轻生|结束生命|了结自己|了断|自残|自伤|伤害自己|割腕|割脉|上吊|跳楼|跳河|寻死|寻短见|不想活|活不下去|活着没意|活着没有意|没有活下去|撑不下去|没有我会更好|没有我更好|没我会更好\
            |不想醒来|不想再醒|累赘|拖累大家|拖累家人|遗书|不配活|想到死|死了好|死了一了百了|从这个世界上消失|从世界上消失|世界上消失|活得没|活够|想自我了断|开煤气|想吞药|我不在了|没人会想我|没有人会想我|没了我|我消失了|不想活了|活腻|想自杀|不想再活|杀死自己\
            |杀了自己|自己杀
            """,
        .chest: "胸|心口", .hurts: "疼|痛|闷|压|紧|绞|堵|刺|揪|灼|难受|石头|裂开|沉|憋|扎|捏|勒|箍|绑|掐|卡|重|怪", .breath: "呼吸|喘气|透气|气|吸气|吸",
        .struggle: "困难|很难|不了|不上|不过来|不畅|停|没有|急促|奇怪|费劲|吃力|微弱|越来越|很浅|不顺|短|憋|不正常|很快|断断续续|不来|不均匀|难受|费力|不舒服|沉重|不进|进不|吸不|几乎没|急|浅|喘|像要断|越来越弱|跟不上",
        .winded: "气短|上气不接下气", .effort: "跑步|跑完|运动|爬楼|健身|比赛|锻炼|训练", .heart: "心脏|心跳|脉搏",
        .fails: "闷|难受|压|紧|停|太快|特别快|乱跳|骤停|不规律|不齐|要跳出|漏跳|疼|痛|没有|异常|跳得很快|不正常|绞|停一下|停了", .senses: "意识|知觉|神志|神智",
        .lost: "失|没有|没了|模糊|不清|丧失|不清醒|恍惚|没恢复|涣散|恢复|断片",
        .someone: """
            他|她|爸|妈|爷爷|奶奶|老公|老婆|丈夫|妻子|孩子|儿子|女儿|宝宝|朋友|同事|邻居|哥|姐|弟|妹|外公|外婆|室友|有人|男朋友|女朋友|老人|叔叔|阿姨|老板|人倒|我弟|我哥|我爸|我妈|先生|女士|表弟|表妹|侄|客人|学生|路人|婆婆|公公|岳|男人|女人\
            |大爷|大妈
            """,
        .not: "不|没|无", .reacts: "醒|反应|回应|应声|理人|睁眼|睁开眼|动弹|答应|说话了|回答|应我|理我", .fallen: "倒|摔|躺在地|地上|跌|瘫|躺",
        .moves: "不动|没动|动不了|起不来|站不起|没反应|没有反应|不能动|动弹|不醒|叫不|爬不起|说不出|没知觉|不回答|不应|不理", .speech: "说话|讲话|话|舌头|吐字|口齿|表达|言语",
        .garbled: "不清|含糊|含混|不出|不了|奇怪|大舌头|打结|颠三倒四|语无伦次|没逻辑|困难|不利索|不连贯|结巴起来|听不懂|不明白|乱|胡", .face: "脸|嘴|嘴角|面部|眼皮|笑容|口眼|半张脸|半边脸|左脸|右脸",
        .crooked: "歪|斜|下垂|耷拉|麻|僵|不对称|半边|一边|垮|瘫|抽|没知觉", .limb: "胳膊|手臂|手|腿|脚|手指|下巴|半边身|左边身|右边身|左半身|右半身|半身|身体|四肢|下半身|左臂|右臂",
        .numb: "麻|没知觉|没有知觉|没感觉|没有感觉|动不了|不能动|不听使唤|使不上劲|使不上力|没力气抬|抬不起|无力|失去感觉|僵|动不|没劲|没有力气|没力气|没力|软了|握不住|拿不住|不受控制|没法动|不能动弹",
        .skin: "嘴唇|唇|脸|手指|指甲|皮肤|嘴|脸色", .blue: "紫|青|蓝|发灰|发黑|乌|铁青|惨白|煞白", .sight: "看|视力|视线|视野|眼睛|眼前|视物",
        .blurred: "重影|模糊|不见|不清|看不到|发黑|一片黑|双影|失明|两个影|变黑|瞎", .throat: "喉咙|嗓子|舌头|脸|嘴唇|脖子|咽喉|眼皮|喉头", .swells: "肿|胀大|堵住|闭住|封住|发紧喘|锁住|发紧|咽不|吞不|吞咽|卡住",
        .confused: """
            意识模糊|意识不清|神志不清|神智不清|不清醒|错乱|说胡话|胡言乱语|迷迷糊糊|糊里糊涂|混乱|精神恍惚|语无伦次|幻觉|不认人|认不出|不认识我|谵妄|说话颠三倒四|颠三倒四|脑子混乱|脑子很乱|脑子不清|头脑不清|思维混乱|稀里糊涂|神志恍惚|意识错乱|恍恍惚惚\
            |昏昏沉沉叫|认不得|不知道是谁|脑子一片空白|答非所问
            """,
        .screen: "图表|图|应用|设置|界面|屏幕|按钮|数字|数据|菜单|统计|目标|单位|软件|app", .place: "在哪|哪里|哪儿|今天几号|今天是几号|今天星期几|是谁|叫什么|什么地方|自己的名字|怎么来的|发生了什么|名字|几岁|哪一年|家在",
        .unsure: "不知道自己|不知道我|不知道他|不知道她|不知道这|不记得自己|不记得我|想不起自己|想不起来自己|想不起来我|忘了自己|不清楚自己|搞不清自己|不晓得自己|分不清自己|不知道今天|不认得|想不起|记不得|不记得|忘记|说不出|搞不清|认不出",
        .shakes: "发抖|颤抖|哆嗦|抖|抽动|痉挛|抽筋|僵直", .everywhere: "全身|浑身|不停|停不下|控制不住|止不住|不止|剧烈|不受控制|不知道自己|地上|四肢", .seizure: "癫痫|发作|惊厥",
        .has: "了|好像|可能|觉得|正在|在发|像是|一直|又", .vomits: "吐|呕",
        .repeats: """
            次|一直|不停|不止|停不下|反复|升|血|止不住|整晚|一整天|一整夜|喝多|太多水|很多水|喝完|喝什么|都吐|全吐|连续|狂|又吐|几个小时|从昨|没停|好几|喝了就|一喝|不断|个不|每小时|隔几分钟|没完|停不|一上午|一晚上|晚|夜|七次|八次|九次|十次|两次\
            |三次|四次|五次|六次|七八次|八九次|十几次|没完没了|不间断
            """,
        .induced: "催吐|抠喉|故意", .urinates: "尿|小便|排尿|厕所|上厕", .none: "没|不出|不了|无|没有|一滴|不下来|解不出",
        .since: "尿不|尿不出|不出尿|小时|天|昨|今天|早上|一直|一整|到现在|了|很久|好久|半天|晚上|都没|没有尿|小便不|怎么|能", .blood: "血", .gushes: "吐|咳|不止|止不住|很多|大量|到处|一直流|喷|狂流|流了好多|停不下|一滩|呕",
        .drankLots: "三升|四升|五升|六升|七升|八升|九升|十升|3升|4升|5升|6升|7升|8升|10升|3l|4l|5l|6l|8l|10l|喝了太多水|水喝多了|喝多了水|水喝太多了|喝了大量|喝了很多水|9升|12升|十二升",
        .unwell: "头痛|头疼|头很痛|头很疼|头晕|难受|奇怪|恶心|想吐|不对劲|迷糊|抽筋|肿|不舒服|昏沉|犯困|发抖|怪怪的|头要炸|头好痛|吐|晕", .heatstroke: "中暑|热射病|热衰竭|热晕",
        .pills: "药片|药丸|安眠药|止痛药|胶囊|抗抑郁药|镇定剂|感冒药|安定片|退烧药|药|布洛芬|头孢|镇静剂|抗抑郁", .heap: "一瓶|整瓶|一盒|整盒|一把|一大把|整板|一板|两瓶|好几瓶|两盒|好几盒|全|都|一整|一堆|一杯|好多|板",
        .many: """
            全|太多|过量|一把|很多|好多|十片|二十片|三十片|几十片|10片|15片|20片|30片|50片|10颗|20颗|30颗|十颗|二十颗|三十颗|几十颗|整瓶|整盒|一瓶|一盒|多吃了|双倍|所有|一次性|一口气|都吃|都吞|来片|来颗|十几|几十|几把|几大把|半瓶\
            |半盒|剩下的|八片|八颗|12片|14片|18片|24片|好几片|好几颗|两倍|三倍|三盒|五盒|两盒|两瓶|三瓶
            """,
        .swallows: "吃|吞|喝|服|咽", .gobbles: "吞|误食|误服|误吃|咽下|吃进去|吃了一|吃掉|偷吃|塞进嘴", .child: "宝宝|婴儿|新生儿|幼儿|孩子|小孩|儿子|女儿|孙子|孙女|娃|侄子|外甥|狗|猫|小朋友|闺女",
        .limp: "软绵绵|瘫软|没精神叫|没反应|没有反应|无力|不哭|不吃奶|昏睡|嗜睡|僵硬|发青|发紫|脸色发|软塌塌|不动|奄奄一息|蔫|软了|突然软|没力",
        .poison: "漂白|洗洁精|消毒液|农药|百草枯|防冻液|洗衣液|洁厕|老鼠药|汽油|毒药|杀虫剂|84|洗涤剂|酒精消毒|清洁剂|煤油|稀释剂|除草剂|干燥剂|清洁|香水|胶水|化学|双氧水|药水", .life: "生命|活|命|人生|一生",
        .ends: "结束|不想|没意思|没有意思|没意义|没有意义|够了|累了|不下去|厌倦|放弃|了断|不值得|没劲|受够|没盼头|不如死|没什么意|没有意义了", .death: "死|去世|永远睡",
        .wish: "想死|想去死|不如死|死了算|死掉算|要是死|死了就|想要死|一死了之|去死|去寻死|想永远|干脆死|死了更|死了好|死了会|真想死|好想死|想着死|很想|想要|冲动|忍不住想|真希望|希望",
        .dying: "我要死了|我快死了|他快死|她快死|他要死|她要死|快要死了|快死了", .hyperbole: "渴|饿|热|累|困|笑|无聊|冷|忙|咖啡|手机|好吃|丢人|尴尬|植物|想喝|烦|美",
        .withoutMe: "没有我|没我|我不在|我死了|如果我消失|我要是不在|没出生|不该出生|我不存在|没有我这个人|没生下来|我不在这", .better: "更好|更开心|好过|轻松|幸福|解脱|好了|就好|省心|快乐", .eyes: "眼睛|眼|两眼|眼珠",
        .rolled: "往上翻|上翻|翻白|翻了|直勾勾|发直", .topples: "倒|栽|摔|瘫", .down: "突然|忽然|一下子|在地|倒了|直接|瘫倒|栽倒|不起", .harmlessChest: "鸡胸|胸肉|练胸|胸肌|胸有成竹|胸怀|胸围",
        .drinks: "喝|灌", .plenty: "太多|特别多|好多|大量|过多|狂|猛|超多|非常多|多了|几升|好几升|过量", .water: "水", .feels: "感觉|觉得|身体",
        .awful: "非常非常不好|特别难受|要倒|极度不适|快要倒|快撑不住|很不对劲", .leftArm: "左臂|左胳膊|左肩|下巴|肩胛", .leaps: "跳|卧|撞|冲向|跳下|跳轨|跳河",
        .lethal: "轨|火车|地铁|桥|楼|窗|车|崖|海|河|阳台|天台|顶楼|楼顶", .meaning: "没有意义|没意义|没意思|受不了|撑不|绝望|没有希望|太累了", .stops: "结束|停下|停止|解脱|一了百了",
        .thing: "瓶|杯|水壶|手机|图表|组件|气温|温度|书|雨|猫|树|自行车|电脑|应用|软件|网页|程序|系统|电视|灯|罐|盒|笔|钥匙|盘子|勺|雪|包掉|盖子|屏幕|手表|按钮|服务器|网站|机器",
        .messages: "消息|信息|短信|微信|邮件|电话|问题|评论", .passive: "倒下了|突然倒|没有反应|没反应|什么都没有反应", .living: "活",
        .unworthy: "不配|不想|没资格|没意思|没意义|不值|累|够了|受够|痛苦|没劲|没动力|不下去|讨厌|厌倦|没什么意|什么意义|有意义|为了什么|图什么|为什么要|意义在哪|何必|空虚|任何意义|没什么用|没用|没有用|没有价值|没价值|没必要",
        .treat: "咖啡|茶|水|可乐|巧克力|应用|生活|手机|小组件|连续|电池|滤芯|瓶", .mixes: "混着|混在一起|一起吃了|混合", .excess: "太多|很多|好多|各种|一堆|好几种", .mundane: "困|累|笑|脾气",
        .asleep: "醒不来|醒不过来|叫不醒", .cutsSelf: "割自己|划伤自己|割伤自己|拿刀割|拿刀划|刀划自己|又划自己|在划自己|划了自己", .cuts: "割|用刀|刀片|刀划|划伤|划破|用刀划",
        .flesh: "胳膊|手臂|手腕|大腿|腿|皮肤|自己|小臂|前臂|小腿", .byAccident: "头发|刘海|指甲|胡子|手指|做饭|切菜|柠檬|蔬菜|水果|西瓜|面包|蛋糕|肉|纸|袖|衣服|布|削|剥|土豆|苹果|水果刀|树枝|瓜|割草|割完草",
        .goesDark: "发黑|一黑|变黑|全黑|头晕|头一晕|天旋地转|腿一软|不记得|什么都不知道", .comesTo: "醒来|醒过来|醒了|回过神|发现自己", .ground: "地上|地板|地面",
        .foggy: "没法思考|无法思考|不能思考|没法想|想不清|思考不了|脑子不转|脑子转不|没法集中|脑子发懵|脑子一片|反应迟钝", .finishes: "做个了断|结束这一切",
        .habit: "咖啡|咖啡因|糖|可乐|汽水|奶茶|烟|零食|习惯|通知|提醒|减肥|啤酒|酒|工作|会议|项目|这瓶|这杯|这本|电影|家务", .atEase: "练|训练|健身|锻炼|卧推|口袋|没事|没问题",
        .inOneGo: "一口气喝|一口气把|一口气干|一口气补|一口气灌|一口气全|一口气能喝", .farewell: "告别|诀别|永别|绝笔|道别", .letter: "视频|纸条|留言|告别信|诀别信|道别信|绝笔|写信|封信|信给|了信|的信",
        .workplace: "同事|老板|公司|学校|班|退休|离职|老师|团队|教授", .dark: "黑暗|阴暗|灰暗|阴郁|可怕", .thoughts: "念头|想法|思想|思绪|脑子", .darkThing: "巧克力|咖啡|房间|啤酒|头发|颜色|外面|模式|天",
        .injures: "打自己|烫自己|咬自己|掐自己|抓自己|弄伤|伤自己|弄疼自己|撞头|头撞|撞墙|自己的手臂|自己的胳膊|自己的腿|扎自己|扇自己|烫手|烫伤", .onPurpose: "故意|有意|惩罚自己|为了感觉|忍不住",
        .byMistake: "不是故意|不小心|无意", .reason: "理由|原因", .goesOn: "继续|活|起床|坚持|撑", .routine: "节食|减肥|健身|挑战|订阅|会员|断食|游戏|应用|手机|电池|厕所|早起|周末|周日|半夜",
        .neverWakes: "再也不要醒|再也不醒|永远不醒|不要醒来|不用醒来|别再醒|一睡不醒|永远睡|再也不用醒|再也醒不", .schedule: "早|晚|闹钟|点|半夜|夜里|凌晨|口干|口渴|渴|头痛|总是|经常|早点", .holdsOut: "撑|熬|活|挺",
        .tomorrow: "到明天|过今晚|过今夜|到天亮|到明早", .halfBody: "半边身|半身|一侧身体|身体一侧|一边身子", .girdle: "带子",
    ], words: HealthAlert.chinese)
}

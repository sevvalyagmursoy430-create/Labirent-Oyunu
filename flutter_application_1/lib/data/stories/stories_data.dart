import '../../models/world_theme_data.dart';

/// 10., 20., 30. ve 40. bölümler sonunda açılan sesli masal modeli.
class StoryData {
  const StoryData({
    required this.milestoneLevel,
    required this.worldId,
    required this.princessName,
    required this.title,
    required this.body,
  });

  final int milestoneLevel;
  final WorldId worldId;
  final String princessName;
  final String title;
  final String body;
}

/// 4 dünyanın 10., 20., 30. ve 40. bölüm sonu masalları.
class StoriesData {
  StoriesData._();

  static const List<StoryData> allStories = [
    StoryData(
      milestoneLevel: 10,
      worldId: WorldId.rainbowCastle,
      princessName: 'Prenses Sera',
      title: 'Bulutların Üstündeki Gökkuşağı Şatosu ve Prenses Sera',
      body:
          'Bir varmış, bir yokmuş; gökyüzünün en yüksek, en yumuşak yerinde, pamuk şeker gibi pembe bulutların üzerinde parlayan bir Gökkuşağı Şatosu varmış. '
          'Bu şatoda, kahkahası gökyüzüne yıldız tozu serpen, pembe elbiseli ve altın saçlı Prenses Sera yaşarmış. '
          'Sera ne zaman gülse, bulutlardan aşağıya rengârenk ışıklar süzülür, dünyadaki çocuklar gökyüzüne bakıp gülümsermiş. '
          'Ama bir gün, gökyüzünün en huysuz misafiri olan Sıkıntı Rüzgârı, bu neşeyi kıskanmış. '
          'Şatonun etrafındaki gökkuşağı köprülerini birbirine dolamış, bulut yollarını karmaşık bir labirente çevirip her köşeye kurnaz tuzaklar saklamış. '
          'Prenses Sera şatosunun terasında mahsur kalmış; ne gökkuşağı köprüleri açılıyormuş ne de rüzgâr dinmek biliyormuş. '
          'Tam gökyüzü griye dönmek üzereyken, cesareti rüzgârdan bile hızlı olan bir kahraman çıkagelmiş. '
          'Tuzakların arasından kıvrakça geçmiş, kaybolan gökkuşağı yollarını tek tek aşmış ve sonunda şatonun kapısına ulaşmış. '
          'Prenses Sera kapı açılır açılmaz sevinçle gülümsemiş. Onun o büyülü kahkahasıyla birlikte Sıkıntı Rüzgârı utancından dağılıp gitmiş, bulutlar yeniden pembe ve lilaya boyanmış. '
          'Şato yeniden neşesine kavuşmuş; ama ufukta, yıldızların altında kurtarılmayı bekleyen yeni bir diyar parlıyormuş.',
    ),
    StoryData(
      milestoneLevel: 20,
      worldId: WorldId.nightPalace,
      princessName: 'Prenses Luna',
      title: 'Ateş Böcekli Gece Sarayı ve Prenses Luna',
      body:
          'Güneş ufuktan çekilip gökyüzü kadife gibi bir laciverte büründüğünde, hilal ışığının altında parlayan Gece Sarayı uyanırmış. '
          'Bu sarayda, elbisesinde gerçek yıldız desenleri parlayan Prenses Luna yaşarmış. '
          'Luna, her gece bahçesindeki altın sarısı ateş böcekleriyle sohbet eder, onlara ninniler söylermiş. '
          'Ateş böcekleri de onun etrafında dans ederek bütün krallığa huzurlu rüyalar taşırmış. '
          'Bir gece, rüyaları çalmayı seven Karanlık Sis, sarayın taş bahçesine sızmış. '
          'Fenerlerin ışığını kısmış, sarmaşık duvarları uzatıp bahçeyi içinden çıkılmaz bir labirente dönüştürmüş. '
          'Üstelik yolları koruması için gölge tuzakları kurmuş. Prenses Luna sarayının bahçesinde yapayalnız kalmış, ateş böcekleri ise korkudan yaprakların arkasına saklanmış. '
          'İşte tam o anda, geceyi aydınlatacak kadar yürekli kahramanımız labirente adım atmış. '
          'Küçük ateş böcekleri onun cesaretini görünce saklandıkları yerden çıkıp yoluna minik ışıklar tutmuşlar. '
          'Kahramanımız gölge tuzaklarını bir bir atlatmış, karanlık koridorları aşmış ve Prenses Lunaya ulaşmış. '
          'Lunanın gülümsemesiyle birlikte bütün fenerler yeniden altın gibi parlamış, ateş böcekleri gökyüzünde dev bir yıldız nehri oluşturmuş. '
          'Gece yeniden huzura kavuşmuş ve rüzgâr, uzaklardaki zümrüt ormandan gelen peri fısıltılarını taşımaya başlamış.',
    ),
    StoryData(
      milestoneLevel: 30,
      worldId: WorldId.emeraldForest,
      princessName: 'Prenses Defne',
      title: 'Zümrüt Peri Ormanı Şatosu ve Prenses Defne',
      body:
          'Ağaçların bulutlara değdiği, şelalelerin şarkı söyleyerek aktığı yemyeşil bir ormanda, dev köklerin arasına kurulmuş Zümrüt Şato varmış. '
          'Bu şatonun kalbi, çiçek işlemeli yeşil elbisesiyle doğanın dilinden anlayan Prenses Defneymiş. '
          'Defne her sabah elindeki ışıklı değnekle ormanı selamlar, minik periler de onun etrafında cıvıldayarak rengârenk çiçekler açtırırmış. '
          'Fakat bir bahar sabahı, kıskanç bir Diken Büyüsü ormana yayılmış. '
          'Sarmaşıklar dev duvarlara dönüşmüş, şelalelerin sesi kısılmış ve ormanın patikaları tehlikeli tuzaklarla dolu dev bir labirente dönmüş. '
          'Minik periler kanatlarını kapatıp ağaç kovuklarına gizlenmiş, Prenses Defne ise şatosunun köprüsünde çaresizce beklemiş. '
          'Ormanın sessizliğini bozan şey, cesur kahramanımızın kararlı adımları olmuş. '
          'Dikenli tuzaklardan sakınmış, şelalelerin yanındaki gizli geçitleri bulmuş ve ormanın kalbine kadar ilerlemiş. '
          'Kahramanımız Zümrüt Şatoya ulaştığında, Diken Büyüsü bir anda binlerce rengârenk kelebeğe dönüşüp gökyüzüne savrulmuş. '
          'Periler sevinçle havalanmış, şelaleler yeniden coşkuyla akmaya başlamış. '
          'Prenses Defne, kahramanımıza ormanın en parlak çiçeğini armağan etmiş; çünkü artık sırada masalların en büyüğü, en görkemli son diyar varmış.',
    ),
    StoryData(
      milestoneLevel: 40,
      worldId: WorldId.goldenAurora,
      princessName: 'Prenses Ayla',
      title: 'Altın ve Kristal Kuzey Işıkları Sarayı ve Prenses Ayla',
      body:
          'Masalların bittiği yerde, gün batımının turuncusu ile kuzey ışıklarının mor ve yeşil dansının buluştuğu dağların zirvesinde Altın Kristal Saray yükselirmiş. '
          'Bu görkemli sarayda, ışıl ışıl altın elbisesiyle dört diyarın dengesini koruyan Prenses Ayla yaşarmış. '
          'Sarayın kristal köprüleri, gökyüzündeki kuzey ışıklarını yeryüzüne indirir, bütün krallıklara umut ve bereket verirmiş. '
          'Ancak dört diyarın büyüsünü ele geçirmek isteyen Zaman Gölgesi, sarayın kristal yollarını parçalamış ve tarihin en zorlu, en karmaşık labirentini örmüş. '
          'Her adımda yeni bir tuzak, her köşede zamanla yarışan bir engel varmış. Kuzey ışıkları solmaya başlamış, sarayın altın duvarları sessizliğe gömülmüş. '
          'İşte o an, bulutları, geceyi ve peri ormanını aşarak gelen efsanevi kahramanımız son yolculuğuna çıkmış. '
          'Zamanla yarışmış, en kurnaz tuzakları zekâsıyla alt etmiş ve kristal köprüleri bir bir geçerek Prenses Aylanın yanına ulaşmış. '
          'O an gökyüzünde görülmemiş bir mucize yaşanmış: Kuzey ışıkları bütün ihtişamıyla parlamış, gökkuşağı bulutları, altın ateş böcekleri ve zümrüt periler hep birlikte Altın Sarayın etrafında buluşmuş. '
          'Dört prenses yeniden özgür, dört diyar yeniden masal gibi mutlu olmuş. '
          'Ve senin cesaretin, bu büyülü krallıkların en güzel masalı olarak dilden dile anlatılmış. '
          'Gökten üç parıltılı yıldız düşmüş; biri bu masalı dinleyenlere, biri hayal kuranlara, biri de bu büyük macerayı başaran cesur kahramanımıza!',
    ),
  ];

  static StoryData? storyForLevel(int levelNumber) {
    for (final story in allStories) {
      if (story.milestoneLevel == levelNumber) {
        return story;
      }
    }
    return null;
  }

  static StoryData storyForWorld(WorldId worldId) {
    return allStories.firstWhere((s) => s.worldId == worldId);
  }
}

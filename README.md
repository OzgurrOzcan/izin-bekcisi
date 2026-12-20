# İzin Bekçisi

İzin Bekçisi, Linux'ta bir dizini tarayıp riskli dosya izinlerini bulan ve
bunları düzeltmeye yardım eden bir Bash aracıdır. Pardus düşünülerek yazıldı.

BLM0365 Linux Araçları ve Kabuk Programlama dersinin 2026-2027 güz dönemi
projesidir. Konusu 3.7 Dosya İzin Denetçisi.

| Hazırlayan | Öğrenci numarası |
|---|---|
| Özgür Özcan | 23360859040 |

## Hangi sorunu çözüyor?

Linux'ta her dosyanın kim tarafından okunabileceğini, değiştirilebileceğini ve
çalıştırılabileceğini izinler belirler. Bu izinler zamanla dağılır. Bir program
çalışmayınca denemek için `chmod 777` verilir ve öyle unutulur. Bilgisayardan
bir kullanıcı silinir ama dosyaları geride kalır.

Bunlar dışarıdan bakınca fark edilmez, çünkü dosyalar normal şekilde açılmaya
devam eder. Sorun başka bir kullanıcı o dosyayı değiştirdiğinde ortaya çıkar.
Yüzlerce dosyanın iznine tek tek `ls -l` ile bakmak da pratik değildir.

İzin Bekçisi bu kontrolü sizin yerinize yapar ve şunları arar.

| Aranan | Neden riskli |
|---|---|
| Herkesin yazabildiği dosya ve dizinler | Bilgisayardaki her kullanıcı içeriğini değiştirebilir |
| Sahibi veya grubu silinmiş dosyalar | Aynı numarayı alan yeni bir kullanıcı bu dosyaların sahibi olur |
| Çalıştırma izni olan betikler | Başkası da yazabiliyorsa içine zararlı bir komut eklenebilir |

## Nasıl çözüyor?

1. Seçtiğiniz dizini alt dizinleriyle birlikte tarar. Bu sırada hiçbir dosyaya
   dokunmaz.
2. Bulduğu dosyalara risk puanı verir ve en risklisini en üste koyar. Böylece
   nereden başlayacağınızı bilirsiniz.
3. Seçtiğiniz dosyaların iznini veya sahibini değiştirir. İsterseniz bütün
   dizine hazır bir izin şablonu uygular.
4. Değişiklikten önceki değerleri saklar. Yanlış bir şey yaparsanız son işlemi
   geri alabilirsiniz.
5. Sonuçları rapor olarak kaydeder. Raporu cron'a eklerseniz kontrol her gün
   kendiliğinden yapılır.

Örneğin herkesin yazabildiği bir `yedek.sh` betiğiniz varsa araç onu listenin
başında YÜKSEK riskle gösterir. Dosyayı işaretleyip yeni izni 755 olarak
yazdığınızda betik çalışmaya devam eder ama içini artık diğer kullanıcılar
değiştiremez.

Bunları yapmak için `find`, `stat`, `chmod` ve `chown` komutlarının
seçeneklerini bilmeniz gerekmez. Araç masaüstünde pencerelerle, terminalde
menüyle veya doğrudan komutla kullanılabilir.

## Kurulum

Önce gerekli paketleri kurun.

Pardus'ta kurmak için

```bash
sudo apt install git whiptail zenity cron
```

Fedora'da kurmak için

```bash
sudo dnf install git newt zenity cronie
sudo systemctl enable --now crond
```

Sonra depoyu indirip aracı çalıştırın.

```bash
git clone https://github.com/OzgurrOzcan/izin-bekcisi.git
cd izin-bekcisi
./izin-bekcisi.sh --yardim
```

Ayrıca bir kurulum adımı yok, araç indirildiği klasörden çalışır. Cron'a rapor
ekledikten sonra klasörü taşırsanız raporu yeniden zamanlamanız gerekir, çünkü
cron satırında betiğin tam yolu yazar.

### Bağımlılıklar

| Program | Pardus paketi | Fedora paketi | Ne için gerekli |
|---|---|---|---|
| Bash 4.4 veya üstü | bash | bash | Aracın kendisi |
| find, stat, awk, sed, grep | sistemde hazır gelir | sistemde hazır gelir | Tarama ve rapor |
| whiptail | whiptail | newt | Terminal arayüzü |
| Zenity | zenity | zenity | Grafik arayüz |
| crontab | cron | cronie | Zamanlanmış rapor |

whiptail, Zenity ve cron yalnızca kendi işlevleri için aranır. Örneğin Zenity
kurulu olmasa da tarama ve terminal arayüzü çalışır. Eksik bir program olursa
araç hangi paketin kurulacağını söyler.

Araç Pardus 25.2 konteynerinde test edildi ve sorunsuz çalıştı. Grafik arayüz de
aynı konteynerdeki XFCE masaüstünde denendi. Aynı testler Debian 12, Debian 13
ve Fedora konteynerlerinde de geçti.

## Kullanım

Araç üç şekilde kullanılabilir. Hangisinin açılacağını ilk parametre belirler.
Aşağıdaki görüntüler Fedora'da, deneme için hazırlanmış bir klasörle alındı.

### Grafik arayüz

```bash
./izin-bekcisi.sh --gui
```

![Grafik arayüzün ana penceresi](ekran-goruntuleri/gui-ana.png)

İlk seçenek bir dizin sorar ve orayı tarar. Bulunan dosyalar en riskliden
başlayarak listelenir. Düzeltmek istediklerinizi işaretleyip Devam düğmesine basın.

![Taramada bulunan dosyalar](ekran-goruntuleri/gui-liste.png)

Ardından yeni izni veya yeni sahibi yazarsınız. İşlem bitince her dosyanın eski
ve yeni değeri gösterilir.

![İzin değişikliğinin sonucu](ekran-goruntuleri/gui-sonuc.png)

Şablon uygularken önce kaç dosyanın değişeceği yazılır, onay verilmeden hiçbir
şeye dokunulmaz.

![Şablon uygulamadan önceki onay](ekran-goruntuleri/gui-sablon.png)

Rapor oluşturulunca içeriği pencerede açılır, bir kopyası da
`~/.izin-bekcisi/raporlar` klasöründe kalır.

![Rapor penceresi](ekran-goruntuleri/gui-rapor.png)

### Terminal arayüzü

Masaüstü olmayan bir bilgisayarda veya SSH ile bağlanınca bu kip kullanılabilir.

```bash
./izin-bekcisi.sh --tui
```

![Terminal arayüzünün ana menüsü](ekran-goruntuleri/tui-ana.png)

Menüdeki işlemler grafik arayüzdekilerle aynıdır. Listede dosyalar boşluk
tuşuyla işaretlenir, Tab ile düğmelere geçilir.

![Terminal arayüzünde dosya seçimi](ekran-goruntuleri/tui-liste.png)

Rapor gibi uzun metinler ok tuşlarıyla kaydırılır, Tab ve Enter ile kapatılır.

![Terminal arayüzünde rapor](ekran-goruntuleri/tui-rapor.png)

### Komut satırı

![Komut satırından tarama, izin değiştirme ve geri alma](ekran-goruntuleri/cli.png)

En çok kullanılan komutlar şunlardır.

```bash
./izin-bekcisi.sh --tara ~/Belgeler                    # üç taramayı birlikte yapar
./izin-bekcisi.sh --yazilabilir ~/Belgeler             # yalnızca herkese yazılabilirler
./izin-bekcisi.sh --izin 644 notlar.txt liste.txt      # izin değiştirir
sudo ./izin-bekcisi.sh --sahip ayse:ayse eski.txt      # sahip değiştirir
./izin-bekcisi.sh --sablon standart ~/Belgeler/proje   # şablon uygular, önce sorar
./izin-bekcisi.sh --geri-al                            # son değişikliği geri alır
./izin-bekcisi.sh --rapor ~/Belgeler                   # rapor yazar, dosya yolunu basar
./izin-bekcisi.sh --cron-ekle ~/Belgeler               # raporu her güne zamanlar
./izin-bekcisi.sh --cron-kaldir                        # zamanlamayı kaldırır
```

Seçeneklerin tamamı `--yardim` ile görülebilir. Dizin yazılmazsa ayarlardaki
`HEDEF_DIZIN` taranır.

Araç işlem başarılıysa 0, işlem sırasında hata olduysa 1, girdi hatalıysa 2
koduyla çıkar.

### Risk düzeyi nasıl belirleniyor?

Herkese yazılabilir olmak 3, sahipsiz olmak 2, çalıştırılabilir betik olmak 1
puandır. Aynı dosyanın puanları toplanır. Toplam 4 ve üstü YÜKSEK, 2 ve 3 ORTA,
1 DÜŞÜK sayılır. Herkesin yazabildiği bir betik bu yüzden listenin başına çıkar.
İçine başkası komut ekleyebilir ve betiği çalıştıran kişi bunu fark etmez.

### İzin şablonları

| Şablon | Dizinler | Dosyalar |
|---|---|---|
| standart | 755 | 644 |
| grup | 750 | 640 |
| ozel | 700 | 600 |

Şablon bütün dosyalara aynı izni verdiği için betiklerin çalıştırma izni de
kalkar. Gerekirse sonradan `--izin 755` ile geri verilebilir. Yanlışlıkla sistemi
bozmamak için şablon `/etc` ve `/usr` gibi sistem dizinlerinde ve ev dizininin
tamamında çalışmaz.

### Bilinmesi gerekenler

- Yalnızca son işlem geri alınabilir.
- Sahip değiştirmek yönetici yetkisi ister. `sudo` ile çalıştırınca günlük ve
  geri alma kaydı root kullanıcısının ev dizininde tutulur, bu yüzden geri
  alırken de `sudo` yazmak gerekir.
- Tarama hiçbir dosyayı değiştirmez. Okuma izni olmayan dizinler atlanır ve
  bunun için uyarı verilir.

## Ayarlar

Ayarlar `ayarlar.conf` dosyasındadır.

| Ayar | Varsayılan | Anlamı |
|---|---|---|
| `HEDEF_DIZIN` | `/home` | Dizin verilmediğinde taranacak yer |
| `HARIC_DIZINLER` | `/proc:/sys:/dev:/run` | Taramada atlanacak dizinler |
| `GUNLUK_DOSYASI` | `~/.izin-bekcisi/izin-bekcisi.log` | Günlük dosyası |
| `RAPOR_DIZINI` | `~/.izin-bekcisi/raporlar` | Raporların yazılacağı yer |
| `RAPOR_ZAMANI` | `0 9 * * *` | Cron zamanı, her gün 09.00 |

Bir ayarı dosyayı değiştirmeden tek seferlik vermek için başına `IB_` ekleyip
ortam değişkeni olarak yazabilirsiniz.

```bash
IB_HEDEF_DIZIN=/srv ./izin-bekcisi.sh --tara
```

## Dosyalar

| Dosya | İçeriği |
|---|---|
| `izin-bekcisi.sh` | Parametreleri okur, ilgili fonksiyonu çağırır |
| `ayarlar.conf` | Ayarlar |
| `lib/ortak.sh` | Ayar okuma, günlük ve hata mesajları |
| `lib/tarama.sh` | Riskli dosyaları bulan taramalar |
| `lib/rapor.sh` | Risk puanı ve rapor |
| `lib/duzeltme.sh` | İzin ve sahip değiştirme, şablonlar, geri alma |
| `lib/zamanlama.sh` | Cron işlemleri |
| `lib/tui.sh` | whiptail ekranları |
| `lib/gui.sh` | Zenity pencereleri |

Üç kip de aynı fonksiyonları çağırır. Arayüz dosyalarında yalnızca pencereler
vardır.

## Zorunlu özellikler

| No | Özellik | Dosya ve satır | Açıklama |
|---|---|---|---|
| 1 | Üç çalışma kipi | [izin-bekcisi.sh:67-76](izin-bekcisi.sh#L67-L76)<br>[lib/gui.sh:181](lib/gui.sh#L181)<br>[lib/tui.sh:160](lib/tui.sh#L160) | Kip ilk parametreyle seçilir. `--gui` ve `--tui` arayüzleri açar, `--tara` gibi seçenekler penceresiz çalışır |
| 2 | Cron ile zamanlama | [lib/zamanlama.sh:49](lib/zamanlama.sh#L49)<br>[lib/zamanlama.sh:65](lib/zamanlama.sh#L65) | `cron_ekle` ve `cron_kaldir` |
| 3 | Günlük tutma | [lib/ortak.sh:60-63](lib/ortak.sh#L60-L63)<br>[lib/tarama.sh:31](lib/tarama.sh#L31) | İşlemler tarihle `>>` ile, `find` hataları `2>>` ile yazılır |
| 4 | Fonksiyonlar | [lib/tarama.sh:42](lib/tarama.sh#L42)<br>[lib/rapor.sh:51](lib/rapor.sh#L51)<br>[lib/duzeltme.sh:67](lib/duzeltme.sh#L67) | `herkese_yazilabilir_bul`, `rapor_olustur` ve `izin_degistir` bunlardan üçü |
| 5 | Koşul ve döngüler | [izin-bekcisi.sh:59](izin-bekcisi.sh#L59)<br>[izin-bekcisi.sh:67](izin-bekcisi.sh#L67)<br>[lib/ortak.sh:36](lib/ortak.sh#L36)<br>[lib/ortak.sh:22](lib/ortak.sh#L22) | Sırayla `if`, `case`, `for`, `while` |
| 6 | Dizi | [lib/tarama.sh:72](lib/tarama.sh#L72)<br>[lib/duzeltme.sh:96](lib/duzeltme.sh#L96) | Tarama listesi ve şablonların ilişkisel dizisi |
| 7 | Pipe zinciri | [lib/rapor.sh:74](lib/rapor.sh#L74) | `cut \| sort \| uniq -c \| sort -rn \| head` |
| 8 | Düzenli ifade | [lib/rapor.sh:45](lib/rapor.sh#L45)<br>[lib/zamanlama.sh:58](lib/zamanlama.sh#L58)<br>[lib/ortak.sh:25](lib/ortak.sh#L25) | `grep` ile satır başı ve sonu eşleme, ayar satırının çözülmesi |
| 9 | Ayarlar | [lib/ortak.sh:18-41](lib/ortak.sh#L18-L41)<br>[ayarlar.conf](ayarlar.conf) | Ayar dosyası ve `IB_` ortam değişkenleri okunur |
| 10 | Hata kontrolü | [lib/duzeltme.sh:51](lib/duzeltme.sh#L51)<br>[lib/ortak.sh:82-86](lib/ortak.sh#L82-L86)<br>[lib/duzeltme.sh:91](lib/duzeltme.sh#L91)<br>[lib/duzeltme.sh:70](lib/duzeltme.sh#L70) | Sırayla çıkış kodu, eksik program, yetkisiz kullanım, hatalı girdi |

## Tanıtım videosu

Bu videoda proje genel olarak anlatılıyor ve grafik arayüzün kullanımı
gösteriliyor.

https://youtu.be/DcWE4tBExok

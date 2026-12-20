# İzin Bekçisi

İzin Bekçisi, Linux'ta bir dizini tarayıp riskli dosya izinlerini bulan ve
bunları düzeltmeye yardım eden bir Bash aracıdır. Pardus düşünülerek yazıldı.

Dosya izinleri zamanla dağılıyor. Bir şey çalışmayınca verilen `chmod 777`
unutulup kalıyor, silinen bir kullanıcının dosyaları sahipsiz duruyor. Bunları
tek tek `ls -l` ile aramak zor olduğu için araç taramayı kendisi yapıyor,
bulduklarını risk sırasına koyuyor ve istenenleri düzeltiyor.

Üç şeyi arar:

- Herkesin yazabildiği dosya ve dizinler
- Sahibi veya grubu sistemde artık olmayan dosyalar
- Çalıştırma izni olan betikler

Bulunan dosyaların izni ya da sahibi değiştirilebilir, bir dizine hazır izin
şablonu uygulanabilir, rapor alınabilir ve bu rapor cron ile her gün
kendiliğinden hazırlanabilir. Yapılan son değişiklik geri alınabilir.

Bu proje BLM0365 Linux Araçları ve Kabuk Programlama dersinin 2026-2027 güz
dönemi projesidir (konu 3.7, Dosya İzin Denetçisi).

## Kurulum

Önce gerekli paketleri kurun.

Pardus:

```bash
sudo apt install git whiptail zenity cron
```

Fedora:

```bash
sudo dnf install git newt zenity cronie
sudo systemctl enable --now crond
```

Sonra depoyu indirip aracı çalıştırın:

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

Testler Debian 12, Debian 13 ve Fedora konteynerlerinde yapıldı. Pardus 23
Debian 12'yi, Pardus 25 de Debian 13'ü temel alır.

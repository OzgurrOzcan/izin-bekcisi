#!/bin/bash
# İzin Bekçisi: Pardus için dosya izin denetçisi
# Bu dosya yalnızca parametreleri okur ve ilgili işlevi çağırır.

# Pipe zincirinde herhangi bir komut hata verirse zincir hatalı sayılsın
set -o pipefail

SURUM="0.1"
KOK_DIZIN="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

# shellcheck source=lib/ortak.sh
source "$KOK_DIZIN/lib/ortak.sh" || exit 1
# shellcheck source=lib/tarama.sh
source "$KOK_DIZIN/lib/tarama.sh" || exit 1
# shellcheck source=lib/rapor.sh
source "$KOK_DIZIN/lib/rapor.sh" || exit 1
# shellcheck source=lib/zamanlama.sh
source "$KOK_DIZIN/lib/zamanlama.sh" || exit 1
# shellcheck source=lib/duzeltme.sh
source "$KOK_DIZIN/lib/duzeltme.sh" || exit 1
# shellcheck source=lib/tui.sh
source "$KOK_DIZIN/lib/tui.sh" || exit 1
# shellcheck source=lib/gui.sh
source "$KOK_DIZIN/lib/gui.sh" || exit 1

yardim_goster() {
    cat <<YARDIM
İzin Bekçisi $SURUM - dosya izin denetçisi

Kullanım: ./izin-bekcisi.sh SEÇENEK

Seçenekler:
  --gui                   Grafik arayüzü açar
  --tui                   Terminal arayüzünü açar
  --tara [DİZİN]          Aşağıdaki üç taramayı birlikte yapar
  --yazilabilir [DİZİN]   Herkesin yazabildiği dosya ve dizinleri listeler
  --sahipsiz [DİZİN]      Sahibi veya grubu silinmiş dosyaları listeler
  --betik [DİZİN]         Çalıştırma izni olan betikleri listeler
  --rapor [DİZİN]         Bulguları rapor dosyasına yazar, dosyanın yolunu basar
  --cron-ekle [DİZİN]     Raporu RAPOR_ZAMANI ayarındaki saatte cron'a ekler
  --cron-kaldir           Zamanlanmış raporu kaldırır
  --cron-durum            Zamanlanmış raporu gösterir
  --izin MOD DOSYA...     Dosyaların iznini değiştirir (örnek: --izin 644 a.txt)
  --sahip KULLANICI[:GRUP] DOSYA...
                          Dosyaların sahibini değiştirir (sudo gerekir)
  --sablon ŞABLON DİZİN [--evet]
                          Dizindeki her şeye hazır izinleri uygular
                          standart: 755/644, grup: 750/640, ozel: 700/600
                          --evet verilirse onay sormaz
  --geri-al               Son izin, sahip veya şablon işlemini geri alır
  --ayarlar               Geçerli ayarları gösterir
  --surum                 Sürüm numarasını gösterir
  --yardim                Bu metni gösterir

DİZİN verilmezse ayarlardaki HEDEF_DIZIN kullanılır.
YARDIM
}

if [ $# -eq 0 ]; then
    yardim_goster
    exit 2
fi

ayarlari_oku "$KOK_DIZIN/ayarlar.conf"
gunluk_hazirla

case "$1" in
    --gui)
        gui_baslat
        ;;
    --tui)
        tui_baslat
        ;;
    --tara)
        tarama_calistir tumunu_bul "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --yardim|-y)
        yardim_goster
        ;;
    --surum)
        echo "$SURUM"
        ;;
    --yazilabilir)
        tarama_calistir herkese_yazilabilir_bul "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --sahipsiz)
        tarama_calistir sahipsiz_bul "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --betik)
        tarama_calistir calistirilabilir_betik_bul "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --rapor)
        rapor_olustur "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --cron-ekle)
        cron_ekle "${2:-${AYAR[HEDEF_DIZIN]}}"
        ;;
    --cron-kaldir)
        cron_kaldir
        ;;
    --cron-durum)
        cron_durum
        ;;
    --izin)
        izin_degistir "${@:2}"
        ;;
    --sahip)
        sahip_degistir "${@:2}"
        ;;
    --sablon)
        sablon_onizle "$2" "$3" || exit $?
        if [ "$4" != "--evet" ] && ! onay_al "Devam edilsin mi?"; then
            echo "Vazgeçildi."
            exit 0
        fi
        sablon_uygula "$2" "$3"
        ;;
    --geri-al)
        geri_al
        ;;
    --ayarlar)
        ayarlari_goster
        ;;
    *)
        hata_bitir 2 "bilinmeyen seçenek: $1 (yardım için --yardim)"
        ;;
esac

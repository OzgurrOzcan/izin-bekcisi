#!/bin/bash
# İzin Bekçisi: Pardus için dosya izin denetçisi
# Bu dosya yalnızca parametreleri okur ve ilgili işlevi çağırır.

SURUM="0.1"
KOK_DIZIN="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"

# shellcheck source=lib/ortak.sh
source "$KOK_DIZIN/lib/ortak.sh" || exit 1
# shellcheck source=lib/tarama.sh
source "$KOK_DIZIN/lib/tarama.sh" || exit 1

yardim_goster() {
    cat <<YARDIM
İzin Bekçisi $SURUM - dosya izin denetçisi

Kullanım: ./izin-bekcisi.sh SEÇENEK

Seçenekler:
  --yazilabilir [DİZİN]   Herkesin yazabildiği dosya ve dizinleri listeler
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
    --yardim|-y)
        yardim_goster
        ;;
    --surum)
        echo "$SURUM"
        ;;
    --yazilabilir)
        dizin="$(dizin_dogrula "${2:-${AYAR[HEDEF_DIZIN]}}")" || exit $?
        herkese_yazilabilir_bul "$dizin"
        gunluk_yaz BILGI "herkese yazılabilir taraması yapıldı: $dizin"
        ;;
    --ayarlar)
        ayarlari_goster
        ;;
    *)
        hata_bitir 2 "bilinmeyen seçenek: $1 (yardım için --yardim)"
        ;;
esac

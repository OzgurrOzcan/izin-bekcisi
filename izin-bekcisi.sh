#!/bin/bash
# İzin Bekçisi: Pardus için dosya izin denetçisi
# Bu dosya yalnızca parametreleri okur ve ilgili işlevi çağırır.

SURUM="0.1"

yardim_goster() {
    cat <<YARDIM
İzin Bekçisi $SURUM - dosya izin denetçisi

Kullanım: ./izin-bekcisi.sh SEÇENEK

Seçenekler:
  --yardim    Bu metni gösterir
  --surum     Sürüm numarasını gösterir
YARDIM
}

if [ $# -eq 0 ]; then
    yardim_goster
    exit 2
fi

case "$1" in
    --yardim|-y)
        yardim_goster
        ;;
    --surum)
        echo "$SURUM"
        ;;
    *)
        echo "Hata: bilinmeyen seçenek: $1 (yardım için --yardim)" >&2
        exit 2
        ;;
esac

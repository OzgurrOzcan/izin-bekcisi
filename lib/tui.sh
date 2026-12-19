#!/bin/bash
# whiptail ile terminal arayüzü. Burada yalnızca ekranlar vardır, asıl işi
# komut satırı kipinin de kullandığı fonksiyonlar yapar.

TUI_BASLIK="İzin Bekçisi"
LISTE_SINIRI=200    # ekranda gösterilecek en fazla satır

# whiptail seçimi stderr'e yazar; seçimi yakalamak için çıkışlar değiştirilir
tui_sor() {
    whiptail --title "$TUI_BASLIK" --ok-button "Tamam" --cancel-button "Geri" "$@" 3>&1 1>&2 2>&3
}

# Sekme karakteri kutunun çerçevesini bozduğu için boşluğa çevrilir. Metin
# kutuya sığmıyorsa kaydırma açılır; o durumda Enter kutuyu kapatmadığı için
# kullanılacak tuşlar başlığa yazılır.
tui_mesaj() {
    local metin baslik="$TUI_BASLIK"
    local -a kaydirma=()
    metin="$(head -n "$LISTE_SINIRI" <<< "${1//$'\t'/  }")"
    if [ "$(fold -s -w 70 <<< "$metin" | wc -l)" -gt 14 ]; then
        kaydirma=(--scrolltext)
        baslik="Ok tuşları: kaydır, Esc: kapat"
    fi
    whiptail --title "$baslik" --ok-button "Tamam" "${kaydirma[@]}" --msgbox "$metin" 20 76
}

# Verilen fonksiyonu çalıştırıp çıktısını gösterir. Fonksiyon alt kabukta
# çalıştığı için hata_bitir arayüzü kapatmaz.
tui_calistir() {
    local cikti sonuc="İşlem tamamlandı."
    cikti="$("$@" 2>&1)" || sonuc="İşlem hatayla bitti."
    tui_mesaj "$sonuc"$'\n\n'"$cikti"
}

# Dizin sorar; kabuk açmadığı için baştaki ~ işareti burada çevrilir
tui_dizin_sor() {
    local dizin
    dizin="$(tui_sor --inputbox "$1" 10 76 "${AYAR[HEDEF_DIZIN]}")" || return 1
    echo "${dizin/#\~/$HOME}"
}

tui_rapor() {
    local dizin rapor
    dizin="$(tui_dizin_sor "Raporu hazırlanacak dizin:")" || return
    if rapor="$(rapor_olustur "$dizin" 2>&1)"; then
        tui_mesaj "Dosya: $rapor"$'\n\n'"$(cat "$rapor")"
    else
        tui_mesaj "$rapor"
    fi
}

tui_gunluk() {
    tui_mesaj "Son kayıtlar:"$'\n\n'"$(tail -n 50 "$GUNLUK")"
}

tui_baslat() {
    local secim
    gerekli_komut whiptail whiptail newt
    if [ ! -t 0 ] || [ ! -t 1 ]; then
        hata_bitir 1 "terminal arayüzü yalnızca bir terminalde açılabilir"
    fi
    gunluk_yaz BILGI "terminal arayüzü açıldı"

    while true; do
        secim="$(whiptail --title "$TUI_BASLIK" --ok-button "Seç" --cancel-button "Çıkış" \
            --menu "Yapılacak işlemi seçin:" 18 76 8 \
            rapor   "Rapor oluştur" \
            gerial  "Son değişikliği geri al" \
            gunluk  "Günlük kayıtlarını göster" \
            3>&1 1>&2 2>&3)" || break
        case "$secim" in
            rapor)  tui_rapor ;;
            gerial) tui_calistir geri_al ;;
            gunluk) tui_gunluk ;;
        esac
    done
}

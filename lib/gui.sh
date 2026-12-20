#!/bin/bash
# Zenity ile grafik arayüz. Terminal arayüzünde olduğu gibi burada da yalnızca
# pencereler vardır, işi ortak fonksiyonlar yapar.

GUI_BASLIK="İzin Bekçisi"

# Bütün pencereler buradan açılır. GTK'nın kendi uyarıları gösterilmez.
gui_pencere() {
    zenity --title "$GUI_BASLIK" "$@" 2> /dev/null
}

# --no-markup olmazsa dosya adındaki & ve < işaretleri metni bozar
gui_bilgi() {
    gui_pencere --info --no-markup --width 420 --ok-label "Tamam" --text "$1"
}

gui_hata() {
    gui_pencere --error --no-markup --width 420 --ok-label "Tamam" --text "$1"
}

gui_onay() {
    gui_pencere --question --no-markup --default-cancel --width 420 \
        --ok-label "Evet" --cancel-label "Hayır" --text "$1"
}

# Uzun metni kaydırılabilen pencerede gösterir
gui_metin() {
    gui_pencere --text-info --width 820 --height 520 --font "Monospace 10" \
        --ok-label "Tamam" --cancel-label "Kapat" <<< "$1"
}

# Uzun sürebilen işlemlerde bekleme penceresi açar ve kapatır
gui_bekle_ac() {
    exec 7> >(gui_pencere --progress --pulsate --auto-close --no-cancel --width 420 --text "$1")
}

# Pencere elle kapatılmışsa yazma hatası betiği bitirmesin diye alt kabukta
gui_bekle_kapat() {
    (echo 100 >&7) 2> /dev/null
    exec 7>&-
}

# Verilen fonksiyonu çalıştırıp çıktısını gösterir. Fonksiyon alt kabukta
# çalıştığı için hata_bitir arayüzü kapatmaz.
gui_calistir() {
    local cikti durum=0
    cikti="$("$@" 2>&1)" || durum=1
    if [ "$(wc -l <<< "$cikti")" -gt 8 ]; then
        gui_metin "$cikti"
    elif [ "$durum" -eq 0 ]; then
        gui_bilgi "$cikti"
    else
        gui_hata "$cikti"
    fi
}

gui_dizin_sor() {
    zenity --title "$1" --file-selection --directory \
        --filename="${AYAR[HEDEF_DIZIN]%/}/" 2> /dev/null
}

gui_rapor() {
    local dizin rapor durum=0
    dizin="$(gui_dizin_sor "Raporu hazırlanacak dizin")" || return
    gui_bekle_ac "Rapor hazırlanıyor..."
    rapor="$(rapor_olustur "$dizin" 2>&1)" || durum=1
    gui_bekle_kapat
    if [ "$durum" -eq 0 ]; then
        gui_metin "Dosya: $rapor"$'\n\n'"$(cat "$rapor")"
    else
        gui_hata "$rapor"
    fi
}

gui_geri_al() {
    if gui_onay "Son izin, sahip veya şablon işlemi geri alınsın mı?"; then
        gui_calistir geri_al
    fi
}

gui_gunluk() {
    gui_metin "$(tail -n 200 "$GUNLUK" | tac)"
}

gui_baslat() {
    local secim
    gerekli_komut zenity zenity zenity
    if [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; then
        hata_bitir 1 "grafik arayüz için masaüstü oturumu gerekir (terminal için --tui)"
    fi
    gunluk_yaz BILGI "grafik arayüz açıldı"

    while true; do
        secim="$(gui_pencere --list --width 520 --height 400 \
            --text "Yapılacak işlemi seçin:" --ok-label "Seç" --cancel-label "Çıkış" \
            --column "Kod" --column "İşlem" --hide-column 1 --print-column 1 \
            rapor   "Rapor oluştur" \
            gerial  "Son değişikliği geri al" \
            gunluk  "Günlük kayıtlarını göster")" || break
        case "$secim" in
            rapor)  gui_rapor ;;
            gerial) gui_geri_al ;;
            gunluk) gui_gunluk ;;
        esac
    done
}

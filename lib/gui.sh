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

# Riskli dosyaları işaret kutulu tabloda gösterir, seçilenlerin yolunu SECILEN
# dizisine koyar. Tablo satırları zenity'ye standart girdiden verilir.
gui_dosya_sec() {
    local dizin="$1" bulgular ek="" duzey izin sahip yol numara numaralar
    local -a yollar=() satirlar=()
    SECILEN=()

    gui_bekle_ac "Dizin taranıyor..."
    bulgular="$(riskleri_bul "$dizin")" || ek=" Bazı dizinler okunamadı."
    gui_bekle_kapat
    if [ -z "$bulgular" ]; then
        gui_bilgi "Riskli dosya bulunmadı: $dizin.$ek"
        return 1
    fi

    while IFS=$'\t' read -r _ duzey izin sahip yol _; do
        yollar+=("$yol")
        satirlar+=(FALSE "${#yollar[@]}" "$duzey" "$izin" "$sahip" "$yol")
    done <<< "$bulgular"

    numaralar="$(printf '%s\n' "${satirlar[@]}" | gui_pencere --list --checklist \
        --width 860 --height 520 --ok-label "Devam" --cancel-label "Geri" \
        --text "${#yollar[@]} riskli dosya var.$ek Düzeltilecekleri işaretleyin." \
        --column "Seç" --column "No" --column "Risk" --column "İzin" --column "Sahip" --column "Yol" \
        --print-column 2 --separator " ")" || return 1
    for numara in $numaralar; do
        SECILEN+=("${yollar[numara - 1]}")
    done
    if [ "${#SECILEN[@]}" -eq 0 ]; then
        gui_bilgi "Dosya işaretlenmedi."
        return 1
    fi
}

gui_tara() {
    local dizin islem deger
    dizin="$(gui_dizin_sor "Taranacak dizin")" || return
    gui_dosya_sec "$dizin" || return

    islem="$(gui_pencere --list --width 460 --height 260 \
        --text "${#SECILEN[@]} dosya seçildi. Ne yapılsın?" --ok-label "Devam" --cancel-label "Geri" \
        --column "Kod" --column "İşlem" --hide-column 1 --print-column 1 \
        izin  "İznini değiştir" \
        sahip "Sahibini değiştir (yönetici yetkisi gerekir)")" || return
    case "$islem" in
        izin)
            deger="$(gui_pencere --entry --entry-text 644 --ok-label "Uygula" --cancel-label "Geri" \
                --text "Yeni izin (dosya için örnek 644, dizin için 755):")" || return
            gui_calistir izin_degistir "$deger" "${SECILEN[@]}"
            ;;
        sahip)
            deger="$(gui_pencere --entry --ok-label "Uygula" --cancel-label "Geri" \
                --text "Yeni sahip (örnek: ayse veya ayse:ogrenciler):")" || return
            gui_calistir sahip_degistir "$deger" "${SECILEN[@]}"
            ;;
    esac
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

gui_sablon() {
    local dizin sablon ad ozet
    local -a satirlar=()
    dizin="$(gui_dizin_sor "Şablon uygulanacak dizin")" || return
    for ad in "${!SABLONLAR[@]}"; do
        satirlar+=("$ad" "${SABLONLAR[$ad]% *}" "${SABLONLAR[$ad]#* }")
    done
    sablon="$(gui_pencere --list --width 460 --height 360 \
        --text "Uygulanacak şablonu seçin:" --ok-label "Devam" --cancel-label "Geri" \
        --column "Şablon" --column "Dizinler" --column "Dosyalar" --print-column 1 \
        "${satirlar[@]}")" || return
    [ -n "$sablon" ] || return

    if ! ozet="$(sablon_onizle "$sablon" "$dizin" 2>&1)"; then
        gui_hata "$ozet"
    elif gui_onay "$ozet"$'\n\n'"Devam edilsin mi?"; then
        gui_calistir sablon_uygula "$sablon" "$dizin"
    fi
}

gui_zamanla() {
    local islem dizin
    islem="$(gui_pencere --list --width 460 --height 360 \
        --text "Otomatik rapor (zaman: ${AYAR[RAPOR_ZAMANI]})" --ok-label "Devam" --cancel-label "Geri" \
        --column "Kod" --column "İşlem" --hide-column 1 --print-column 1 \
        ekle   "Raporu cron'a ekle" \
        kaldir "Zamanlanmış raporu kaldır" \
        durum  "Zamanlanmış raporu göster")" || return
    case "$islem" in
        ekle)
            dizin="$(gui_dizin_sor "Düzenli raporlanacak dizin")" || return
            gui_calistir cron_ekle "$dizin"
            ;;
        kaldir) gui_calistir cron_kaldir ;;
        durum)  gui_calistir cron_durum ;;
    esac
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
            tara    "Dizini tara ve seçilen dosyaları düzelt" \
            sablon  "Dizine izin şablonu uygula" \
            rapor   "Rapor oluştur" \
            zamanla "Raporu cron ile zamanla" \
            gerial  "Son değişikliği geri al" \
            gunluk  "Günlük kayıtlarını göster")" || break
        case "$secim" in
            tara)   gui_tara ;;
            sablon) gui_sablon ;;
            rapor)  gui_rapor ;;
            zamanla) gui_zamanla ;;
            gerial) gui_geri_al ;;
            gunluk) gui_gunluk ;;
        esac
    done
}

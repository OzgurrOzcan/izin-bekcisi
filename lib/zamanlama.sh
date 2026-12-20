#!/bin/bash
# Raporun cron ile kendiliğinden çalışmasını sağlayan fonksiyonlar

# Aracın eklediği satırı diğerlerinden ayıran işaret
CRON_ISARETI="# izin-bekcisi"

# Kullanıcının crontab içeriğini yazar. Boş crontab hata sayılmaz, ama başka
# bir nedenle okunamıyorsa üzerine yazmamak için betik durur.
crontab_oku() {
    local icerik
    if icerik="$(LC_ALL=C crontab -l 2>&1)"; then
        echo "$icerik"
    elif ! grep -qi "no crontab for" <<< "$icerik"; then
        hata_bitir 1 "crontab okunamadı: $icerik"
    fi
}

# Metni crontab satırına güvenle yazılacak hale getirir. Tek tırnak içine
# alınır; cron % işaretini satır sonu saydığı için o da kaçışlanır.
cron_tirnakla() {
    printf "'%s'" "$(sed -e "s/'/'\\\\''/g" -e 's/%/\\%/g' <<< "$1")"
}

# Beş alanlı cron zamanını denetler. Pardus'taki crontab 99 gibi geçersiz bir
# dakikayı uyarmadan kabul ettiği için sınırlara burada bakılır.
cron_zamani_gecerli() {
    local -a alanlar parcalar en_az=(0 0 1 1 0) en_cok=(59 23 31 12 7)
    local i parca bas son
    read -ra alanlar <<< "$1"
    [ "${#alanlar[@]}" -eq 5 ] || return 1

    for i in "${!alanlar[@]}"; do
        [[ "${alanlar[i]}" =~ ^,|,,|,$ ]] && return 1
        IFS=, read -ra parcalar <<< "${alanlar[i]}"
        for parca in "${parcalar[@]}"; do
            # Kabul edilenler: *  5  1-5  ve bunların */10 gibi adımlı hali
            [[ "$parca" =~ ^(\*|([0-9]{1,2})(-([0-9]{1,2}))?)(/[1-9][0-9]?)?$ ]] || return 1
            [ "${BASH_REMATCH[1]}" = "*" ] && continue
            bas="${BASH_REMATCH[2]}"
            son="${BASH_REMATCH[4]:-$bas}"
            if [ "$bas" -lt "${en_az[i]}" ] || [ "$son" -gt "${en_cok[i]}" ] || [ "$bas" -gt "$son" ]; then
                return 1
            fi
        done
    done
}

# Kullanım: cron_ekle DİZİN. Önceden eklenmiş satır varsa yenisiyle değişir.
cron_ekle() {
    local dizin zaman="${AYAR[RAPOR_ZAMANI]}" mevcut satir
    gerekli_komut crontab cron cronie
    dizin="$(dizin_dogrula "$1")" || exit $?
    cron_zamani_gecerli "$zaman" ||
        hata_bitir 2 "RAPOR_ZAMANI geçersiz: '$zaman' (örnek: 0 9 * * *)"
    mevcut="$(crontab_oku)" || exit $?

    satir="$zaman $(cron_tirnakla "$KOK_DIZIN/izin-bekcisi.sh") --rapor $(cron_tirnakla "$dizin") > /dev/null 2>> $(cron_tirnakla "$GUNLUK") $CRON_ISARETI"
    if ! { [ -n "$mevcut" ] && grep -v "$CRON_ISARETI\$" <<< "$mevcut"; echo "$satir"; } | crontab - >> "$GUNLUK" 2>&1; then
        hata_bitir 1 "crontab güncellenemedi, ayrıntı: $GUNLUK"
    fi
    gunluk_yaz BILGI "cron görevi eklendi: $zaman $dizin"
    echo "Rapor zamanlandı ($zaman): $dizin"
}

cron_kaldir() {
    local mevcut
    gerekli_komut crontab cron cronie
    mevcut="$(crontab_oku)" || exit $?
    if ! grep -q "$CRON_ISARETI\$" <<< "$mevcut"; then
        echo "Zamanlanmış rapor yok."
        return 0
    fi
    grep -v "$CRON_ISARETI\$" <<< "$mevcut" | crontab - >> "$GUNLUK" 2>&1
    if [ "${PIPESTATUS[1]}" -ne 0 ]; then
        hata_bitir 1 "crontab güncellenemedi, ayrıntı: $GUNLUK"
    fi
    gunluk_yaz BILGI "cron görevi kaldırıldı"
    echo "Zamanlanmış rapor kaldırıldı."
}

cron_durum() {
    local mevcut
    gerekli_komut crontab cron cronie
    mevcut="$(crontab_oku)" || exit $?
    grep "$CRON_ISARETI\$" <<< "$mevcut" || echo "Zamanlanmış rapor yok."
}

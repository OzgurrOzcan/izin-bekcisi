#!/bin/bash
# Riskli izinleri bulan fonksiyonlar. Hiçbiri dosyalarda değişiklik yapmaz.
# Her bulgu bir satırdır: izin<TAB>sahip:grup<TAB>yol

# Verilen dizini denetler ve tam yolunu yazar
dizin_dogrula() {
    if [ ! -d "$1" ]; then
        hata_bitir 2 "dizin bulunamadı: $1"
    elif [ ! -r "$1" ] || [ ! -x "$1" ]; then
        hata_bitir 1 "dizini okuma yetkiniz yok: $1 (sudo ile deneyin)"
    fi
    readlink -f "$1"
}

# find komutunu hariç tutulan dizinleri atlayarak çalıştırır.
# Kullanım: haricsiz_find DİZİN find-koşulları...
haricsiz_find() {
    local dizin="$1" haric
    local -a liste atla=()
    shift

    IFS=: read -ra liste <<< "${AYAR[HARIC_DIZINLER]}"
    for haric in "${liste[@]}"; do
        haric="${haric%/}"    # find yolu sonda / olmadan karşılaştırır
        # Kullanıcı bu dizini açıkça istediyse atlanmaz
        [ -z "$haric" ] || [ "$haric" = "$dizin" ] && continue
        atla+=(-path "$haric" -prune -o)
    done

    # Okunamayan dizinlerin hataları günlüğe gider, find 0 dışında kod döndürür
    find "$dizin" "${atla[@]}" "$@" 2>> "$GUNLUK"
}

# Koşula uyan dosyaları bulgu biçiminde yazar. Dosya adındaki satır sonu ?
# olarak gösterilir, yoksa tek dosya listede iki ayrı satır gibi görünürdü.
dizinde_ara() {
    haricsiz_find "$@" -printf '%m\t%u:%g\t%p\0' | tr '\n\0' '?\n'
}

# Herkesin yazabildiği dosyalar ve dizinler. /tmp gibi sticky bit taşıyan
# dizinlerde başkasının dosyası silinemediği için bunlar listelenmez.
herkese_yazilabilir_bul() {
    dizinde_ara "$1" \( -type f -o -type d ! -perm -1000 \) -perm -0002
}

# Sahibi veya grubu sistemde kayıtlı olmayan dosyalar. Genellikle silinmiş
# bir kullanıcıdan kalır; aynı numarayı alan yeni kullanıcı bunlara sahip olur.
sahipsiz_bul() {
    dizinde_ara "$1" \( -nouser -o -nogroup \)
}

# Dosya kabuk uzantılıysa veya #! ile başlıyorsa betik sayılır
betik_mi() {
    local bas=""
    [[ "$1" =~ \.(sh|bash)$ ]] && return 0
    [ -r "$1" ] || return 1
    IFS= read -r -n 2 bas 2>/dev/null < "$1"
    [ "$bas" = "#!" ]
}

# Çalıştırma izni olan betikler. Derlenmiş programlar listelenmez.
calistirilabilir_betik_bul() {
    local izin sahip yol
    dizinde_ara "$1" -type f -perm /111 | while IFS=$'\t' read -r izin sahip yol; do
        if betik_mi "$yol"; then
            printf '%s\t%s\t%s\n' "$izin" "$sahip" "$yol"
        fi
    done
}

# --tara ile sırayla çalıştırılan taramalar
TARAMALAR=(herkese_yazilabilir sahipsiz calistirilabilir_betik)

# Bütün taramaları yapar, her satırın başına bulgunun türünü ekler
tumunu_bul() {
    local tur durum=0
    for tur in "${TARAMALAR[@]}"; do
        "${tur}_bul" "$1" | sed "s/^/$tur\t/" || durum=1
    done
    return "$durum"
}

# Bir taramayı dizin kontrolü, uyarı ve günlük kaydıyla birlikte çalıştırır.
# Kullanım: tarama_calistir FONKSİYON DİZİN
tarama_calistir() {
    local dizin
    dizin="$(dizin_dogrula "$2")" || exit $?

    if ! "$1" "$dizin"; then
        gunluk_yaz HATA "okunamayan dizinler yukarıda listelendi: $dizin"
        echo "Uyarı: bazı dizinler okunamadı, ayrıntı: $GUNLUK" >&2
    fi
    gunluk_yaz BILGI "$1 çalıştırıldı: $dizin"
}

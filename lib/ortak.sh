#!/bin/bash
# Bütün kiplerin kullandığı ortak fonksiyonlar

# Ayar dosyasında kabul edilen anahtarlar ve varsayılan değerleri
declare -A AYAR=(
    [HEDEF_DIZIN]="/home"
    [HARIC_DIZINLER]="/proc:/sys:/dev:/run"
)

# Ayar dosyasını satır satır okur. Dosya source edilmez; böylece içine
# yazılmış bir komut yanlışlıkla çalışmaz.
ayarlari_oku() {
    local dosya="$1" satir anahtar ortam

    if [ -r "$dosya" ]; then
        while IFS= read -r satir || [ -n "$satir" ]; do
            [[ "$satir" =~ ^[[:space:]]*(#|$) ]] && continue
            if [[ "$satir" =~ ^([A-Z_]+)=(.*)$ ]] && [ -n "${AYAR[${BASH_REMATCH[1]}]+var}" ]; then
                AYAR[${BASH_REMATCH[1]}]="${BASH_REMATCH[2]}"
            else
                echo "Uyarı: ayar satırı atlandı: $satir" >&2
            fi
        done < "$dosya"
    else
        echo "Uyarı: $dosya okunamadı, varsayılan ayarlar kullanılıyor" >&2
    fi

    # Ortam değişkeni ayar dosyasından önceliklidir
    for anahtar in "${!AYAR[@]}"; do
        ortam="IB_$anahtar"
        [ -n "${!ortam}" ] && AYAR[$anahtar]="${!ortam}"
    done
    return 0
}

ayarlari_goster() {
    local anahtar
    for anahtar in "${!AYAR[@]}"; do
        echo "$anahtar=${AYAR[$anahtar]}"
    done | sort
}

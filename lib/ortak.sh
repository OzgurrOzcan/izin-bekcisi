#!/bin/bash
# Bütün kiplerin kullandığı ortak fonksiyonlar

# Günlük, rapor ve geri alma kaydının varsayılan yeri
VERI_DIZINI="$HOME/.izin-bekcisi"

# Ayar dosyasında kabul edilen anahtarlar ve varsayılan değerleri
declare -A AYAR=(
    [HEDEF_DIZIN]="/home"
    [HARIC_DIZINLER]="/proc:/sys:/dev:/run"
    [GUNLUK_DOSYASI]=""
    [RAPOR_DIZINI]=""
    [RAPOR_ZAMANI]="0 9 * * *"
)

# Ayar dosyasını satır satır okur. Dosya source edilmez; böylece içine
# yazılmış bir komut yanlışlıkla çalışmaz.
ayarlari_oku() {
    local dosya="$1" satir anahtar ortam

    if [ -r "$dosya" ]; then
        while IFS= read -r satir || [ -n "$satir" ]; do
            [[ "$satir" =~ ^[[:space:]]*(#|$) ]] && continue
            # [A-Z] Türkçe dil ayarında I harfini kapsamaz, [:upper:] kapsar
            if [[ "$satir" =~ ^([[:upper:]_]+)=(.*)$ ]] && [ -n "${AYAR[${BASH_REMATCH[1]}]+var}" ]; then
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

# Günlük dosyasını hazırlar. Yazılamıyorsa araç yine çalışır, kayıt tutulmaz.
gunluk_hazirla() {
    GUNLUK="${AYAR[GUNLUK_DOSYASI]:-$VERI_DIZINI/izin-bekcisi.log}"
    if ! { mkdir -p "$(dirname "$GUNLUK")" && touch "$GUNLUK"; } 2>/dev/null; then
        echo "Uyarı: günlük dosyası yazılamıyor: $GUNLUK" >&2
        GUNLUK=/dev/null
    fi
}

# Kullanım: gunluk_yaz BILGI|HATA "mesaj"
gunluk_yaz() {
    local mesaj="${2//$'\n'/ }"    # satır sonu içeren dosya adı kaydı bölmesin
    printf '%s [%s] %s: %s\n' "$(date '+%F %T')" "$1" "$(id -un)" "$mesaj" >> "$GUNLUK"
}

# Komut satırında evet/hayır sorar, boş cevap hayır sayılır
onay_al() {
    local cevap
    read -r -p "$1 [e/H] " cevap
    [[ "$cevap" =~ ^([eE]|[eE]vet)$ ]]
}

# Hatayı ekrana ve günlüğe yazıp betiği bitirir.
# Çıkış kodları: 1 işlem hatası, 2 hatalı girdi
hata_bitir() {
    echo "Hata: $2" >&2
    gunluk_yaz HATA "$2"
    exit "$1"
}

# Komut kurulu değilse hangi paketin kurulacağını söyler.
# Kullanım: gerekli_komut KOMUT PARDUS_PAKETİ FEDORA_PAKETİ
gerekli_komut() {
    if ! command -v "$1" > /dev/null; then
        hata_bitir 1 "$1 bulunamadı. Pardus: sudo apt install $2, Fedora: sudo dnf install $3"
    fi
}

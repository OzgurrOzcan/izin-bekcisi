#!/bin/bash
# Dosyaların iznini ve sahibini değiştiren fonksiyonlar

# Bir dosyada değişiklik yapılabilir mi? Sembolik link kabul edilmez, çünkü
# chmod ve chown linkin kendisini değil gösterdiği dosyayı değiştirir.
degistirilebilir_mi() {
    if [ -L "$1" ]; then
        echo "Atlandı, sembolik link: $1" >&2
        gunluk_yaz HATA "sembolik link atlandı: $1"
        return 1
    elif [ ! -e "$1" ]; then
        echo "Atlandı, dosya yok: $1" >&2
        gunluk_yaz HATA "dosya bulunamadı: $1"
        return 1
    fi
}

# Verilen komutu her dosyaya uygular, eski ve yeni değeri günlüğe yazar.
# Kullanım: dosyalara_uygula KOMUT DEĞER STAT_BİÇİMİ DOSYA...
# Dosyalardan biri bile değiştirilemezse 1 döner.
dosyalara_uygula() {
    local komut="$1" deger="$2" bicim="$3" dosya eski yeni hatali=0
    shift 3

    for dosya in "$@"; do
        if ! degistirilebilir_mi "$dosya"; then
            hatali=$((hatali + 1))
            continue
        fi
        eski="$(stat -c "$bicim" -- "$dosya")"
        if "$komut" "$deger" -- "$dosya" 2>> "$GUNLUK"; then
            yeni="$(stat -c "$bicim" -- "$dosya")"
            echo "$dosya: $eski -> $yeni"
            gunluk_yaz BILGI "$komut $dosya: $eski -> $yeni"
        else
            echo "Değiştirilemedi, yetkiniz olmayabilir: $dosya" >&2
            gunluk_yaz HATA "$komut $deger başarısız: $dosya"
            hatali=$((hatali + 1))
        fi
    done

    [ "$hatali" -eq 0 ]
}

# Kullanım: izin_degistir 644 DOSYA...
izin_degistir() {
    local izin="$1"
    shift
    [[ "$izin" =~ ^[0-7]{3,4}$ ]] || hata_bitir 2 "geçersiz izin: '$izin' (örnek: 644)"
    [ $# -gt 0 ] || hata_bitir 2 "dosya verilmedi"
    dosyalara_uygula chmod "$izin" '%a' "$@"
}

# Kullanım: sahip_degistir KULLANICI[:GRUP] DOSYA...  (yalnız grup için :GRUP)
sahip_degistir() {
    local sahip="$1" kullanici grup
    shift
    if [ -z "$sahip" ] || [[ ! "$sahip" =~ ^([^:]*)(:([^:]+))?$ ]]; then
        hata_bitir 2 "geçersiz sahip: '$sahip' (örnek: ayse:ogrenciler)"
    fi
    kullanici="${BASH_REMATCH[1]}"
    grup="${BASH_REMATCH[3]}"

    if [ -n "$kullanici" ] && ! getent passwd "$kullanici" > /dev/null; then
        hata_bitir 2 "kullanıcı bulunamadı: $kullanici"
    elif [ -n "$grup" ] && ! getent group "$grup" > /dev/null; then
        hata_bitir 2 "grup bulunamadı: $grup"
    fi
    [ $# -gt 0 ] || hata_bitir 2 "dosya verilmedi"
    [ "$EUID" -eq 0 ] || hata_bitir 1 "sahip değiştirmek için yönetici yetkisi gerekir (sudo ile çalıştırın)"
    dosyalara_uygula chown "$sahip" '%U:%G' "$@"
}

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

# Hazır izin şablonları: [ad]="dizin_izni dosya_izni"
declare -A SABLONLAR=(
    [standart]="755 644"
    [grup]="750 640"
    [ozel]="700 600"
)

# Şablon toplu değişiklik yaptığı için sistem dizinlerinde ve ev dizininin
# tamamında çalışmaz. Örneğin ~/.ssh içindeki anahtarlar 644 olmamalıdır.
sablona_uygun_dizin() {
    local dizin
    dizin="$(dizin_dogrula "$1")" || exit $?
    if [[ "$dizin" =~ ^/(bin|boot|dev|etc|lib[^/]*|proc|run|sbin|sys|usr)(/|$) ]] ||
       [[ "$dizin" =~ ^/(home(/[^/]+)?|opt|root|srv|tmp|var)?$ ]] ||
       [ "$dizin" = "$(readlink -f "$HOME")" ]; then
        hata_bitir 2 "şablon bu dizine uygulanamaz: $dizin (bir alt dizin seçin)"
    fi
    echo "$dizin"
}

# İzni şablondan farklı olanları NUL ile ayırarak yazar (TÜR: d veya f).
# chmod dizinlerdeki setgid bitini koruduğu için 2755 de 755 sayılır.
sablondan_farkli() {
    local dizin="$1" tur="$2" izin="$3"
    haricsiz_find "$dizin" -type "$tur" ! -perm "$izin" ! -perm "2$izin" -print0
}

# Şablon uygulanırsa kaç dizin ve dosyanın değişeceğini yazar
sablon_onizle() {
    local dizin dizin_izni dosya_izni dizin_sayisi dosya_sayisi ek=""
    if [ -z "$1" ] || [ -z "${SABLONLAR[$1]}" ]; then
        hata_bitir 2 "şablon bulunamadı: '$1' (seçenekler: ${!SABLONLAR[*]})"
    fi
    dizin="$(sablona_uygun_dizin "$2")" || exit $?
    read -r dizin_izni dosya_izni <<< "${SABLONLAR[$1]}"

    dizin_sayisi="$(sablondan_farkli "$dizin" d "$dizin_izni" | tr -cd '\0' | wc -c)" ||
        ek=" (okunamayan dizinler var, sayı artabilir)"
    dosya_sayisi="$(sablondan_farkli "$dizin" f "$dosya_izni" | tr -cd '\0' | wc -c)"
    echo "$dizin: $dizin_sayisi dizin $dizin_izni, $dosya_sayisi dosya $dosya_izni yapılacak$ek"
}

# Kullanım: sablon_uygula ŞABLON DİZİN
sablon_uygula() {
    local dizin dizin_izni dosya_izni onceki="" durum=0
    local -a liste
    sablon_onizle "$1" "$2" > /dev/null || exit $?
    dizin="$(readlink -f "$2")"
    read -r dizin_izni dosya_izni <<< "${SABLONLAR[$1]}"

    # Önce dizinler: kapalı bir dizin açılmadan içindekiler görünmez. Bu yüzden
    # yeni dizin çıktığı sürece arama tekrarlanır.
    while mapfile -d '' -t liste < <(sablondan_farkli "$dizin" d "$dizin_izni"); do
        [ "${liste[*]}" = "$onceki" ] && break
        onceki="${liste[*]}"
        dosyalara_uygula chmod "$dizin_izni" '%a' "${liste[@]}" || durum=1
    done
    mapfile -d '' -t liste < <(sablondan_farkli "$dizin" f "$dosya_izni")
    dosyalara_uygula chmod "$dosya_izni" '%a' "${liste[@]}" || durum=1

    gunluk_yaz BILGI "$1 şablonu uygulandı: $dizin"
    return "$durum"
}

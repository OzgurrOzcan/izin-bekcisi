#!/bin/bash
# Tarama bulgularından rapor üreten fonksiyonlar

# Bulguların raporda ve arayüzde görünen adları
declare -A TUR_ADI=(
    [herkese_yazilabilir]="Herkese yazılabilir"
    [sahipsiz]="Sahibi olmayan"
    [calistirilabilir_betik]="Çalıştırılabilir betik"
)

# Aynı dosyanın bulgularını birleştirir ve risk puanına göre sıralar.
# Puan: herkese yazılabilir 3, sahipsiz 2, çalıştırılabilir betik 1. Herkesin
# yazabildiği bir betik 4 puan alır, çünkü içine başkası komut ekleyebilir.
risk_puanla() {
    awk -F '\t' '
        BEGIN {
            puan["herkese_yazilabilir"] = 3
            puan["sahipsiz"] = 2
            puan["calistirilabilir_betik"] = 1
        }
        {
            toplam[$4] += puan[$1]
            bilgi[$4] = $2 "\t" $3
            neden[$4] = neden[$4] (neden[$4] ? "," : "") $1
        }
        END {
            for (yol in toplam) {
                duzey = toplam[yol] >= 4 ? "YÜKSEK" : toplam[yol] >= 2 ? "ORTA" : "DÜŞÜK"
                print toplam[yol], duzey, bilgi[yol], yol, neden[yol]
            }
        }' OFS='\t' | sort -t $'\t' -k1,1nr -k5
}

# Dizini tarar, riskli dosyaları en risklisi başta olacak şekilde yazar.
# Arayüzlerin seçim listeleri bunu kullanır. Okunamayan dizin varsa 1 döner.
riskleri_bul() {
    gunluk_yaz BILGI "arayüzden tarama yapıldı: $1"
    tumunu_bul "$1" | risk_puanla
}

# Bulgu türüne göre kaç dosya bulunduğunu yazar. Girdi: tumunu_bul çıktısı
ozet_yaz() {
    local tur
    for tur in "${TARAMALAR[@]}"; do
        echo "  ${TUR_ADI[$tur]}: $(grep -c "^$tur"$'\t' <<< "$1")"
    done
}

# Raporu ayarlardaki dizine yazar ve dosyanın yolunu ekrana basar.
# Kullanım: rapor_olustur DİZİN
rapor_olustur() {
    local dizin bulgular uyari="" klasor dosya
    dizin="$(dizin_dogrula "$1")" || exit $?
    klasor="${AYAR[RAPOR_DIZINI]:-$VERI_DIZINI/raporlar}"
    mkdir -p "$klasor" 2>> "$GUNLUK" || hata_bitir 1 "rapor dizini oluşturulamadı: $klasor"
    dosya="$klasor/izin-raporu_$(date '+%Y-%m-%d_%H%M%S').txt"

    bulgular="$(tumunu_bul "$dizin")" || uyari="Uyarı: bazı dizinler okunamadı, rapor eksik olabilir."

    # Riskli dosyaların listesi başkalarına görünmesin diye umask 077
    if ! (
        umask 077
        {
            echo "İzin Bekçisi raporu"
            echo "Tarih     : $(date '+%d.%m.%Y %H:%M')"
            echo "Bilgisayar: $(uname -n)"
            echo "Dizin     : $dizin"
            [ -n "$uyari" ] && echo "$uyari"
            echo
            echo "ÖZET"
            ozet_yaz "$bulgular"
            echo
            echo "EN ÇOK BULGUSU OLAN SAHİPLER"
            [ -n "$bulgular" ] && cut -f3 <<< "$bulgular" | sort | uniq -c | sort -rn | head -n 5
            echo
            echo "BULGULAR (puan, düzey, izin, sahip, yol, neden)"
            if [ -n "$bulgular" ]; then
                risk_puanla <<< "$bulgular"
            else
                echo "Riskli dosya bulunmadı."
            fi
        } > "$dosya"
    ) 2>> "$GUNLUK"; then
        hata_bitir 1 "rapor yazılamadı: $dosya"
    fi

    gunluk_yaz BILGI "rapor yazıldı: $dosya"
    echo "$dosya"
}

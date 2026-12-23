# Çok Katlı Otopark Kontrol Sistemi

VHDL ile tasarlanan kontrolcü, girişte aracı en boş kata yönlendirir. Kapı ve rampa sensörlerinden gelen sinyallerle araç geçişlerini izler, bariyerleri yönetir ve her katın doluluğunu hesaplar.

Varsayılan yapılandırmada 3 katın her birinde 10 araçlık yer bulunur. [Üst modülde](otoparkKodlari/kaynak/otoparkKontrol.vhd) `KAT_SAYISI` ve `KAT_KAPASITESI` değerlerini değiştirerek farklı kapasiteleri deneyebilirsiniz.

## Simülasyon

Önce [kaynak dosyalarını](otoparkKodlari/kaynak), ardından [test dosyalarını](otoparkKodlari/testbench) aynı çalışma kütüphanesinde derleyin. Simülasyonun üst modülü olarak aşağıdakilerden birini seçin.

| Test modülü | Kapsam |
| --- | --- |
| `otoparkTb` | `SENARYO_NO = 0` ile 19 senaryoyu çalıştırır. Bunlar arasında yarım kalan geçişler, dolu otopark, sensör sırası hataları, zaman aşımı ve acil durum bulunur. |
| `otoparkParametrikTb` | Varsayılan olarak 4 kat ve kat başına 2 araçla çalışır. Otopark dolana kadar her araçtan sonra sonuçları beklenen değerlerle karşılaştırır. |

Simülasyon sonunda konsoldaki `SONUC` satırından hatalı kontrol sayısını görebilirsiniz.
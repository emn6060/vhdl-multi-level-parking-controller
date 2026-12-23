library ieee;
use ieee.std_logic_1164.all;

-- Toplam ve kat bazinda arac sayilarini, kata yonlendirilmis yoldaki araclari ve en bos kati tutar.
entity aracSayaci is
    generic (
        KAT_SAYISI     : positive := 3;
        KAT_KAPASITESI : positive := 10
    );
    port (
        clk, rst               : in  std_logic;
        girisTamam, cikisTamam : in  std_logic;
        atananKat, izlenenKat  : in  integer range 0 to KAT_SAYISI - 1;
        kataGiris, kattanCikis : in  std_logic_vector(KAT_SAYISI - 1 downto 0);
        toplamArac             : out integer range 0 to KAT_SAYISI * KAT_KAPASITESI;
        izlenenKatArac         : out integer range 0 to KAT_KAPASITESI;
        enBosKat               : out integer range 0 to KAT_SAYISI - 1;
        sayimHatasi            : out std_logic
    );
end entity aracSayaci;

architecture davranis of aracSayaci is

    constant TOPLAM_KAPASITE : positive := KAT_SAYISI * KAT_KAPASITESI;

    type KatSayilari is array (0 to KAT_SAYISI - 1) of integer range 0 to KAT_KAPASITESI;

    signal toplam  : integer range 0 to TOPLAM_KAPASITE := 0;
    signal katlar  : KatSayilari := (others => 0);
    signal yoldaki : KatSayilari := (others => 0);

    -- Kat sayisi ile o kata yonlendirilmis yoldaki arac toplami en kucuk olan kati bulur; esitlikte kucuk numara kalir.
    function enBosKatiBul(kat : KatSayilari; yol : KatSayilari) return integer is
        variable enBos : integer range 0 to KAT_SAYISI - 1 := 0;
    begin
        for i in 1 to KAT_SAYISI - 1 loop
            if kat(i) + yol(i) < kat(enBos) + yol(enBos) then
                enBos := i;
            end if;
        end loop;
        return enBos;
    end enBosKatiBul;

begin

    -- Sayaclari gunceller; sinir disi sayimda veya kat toplami toplam araci asarsa sayim hatasi uretir.
    process (clk)
        variable yeniToplam : integer range 0 to TOPLAM_KAPASITE;
        variable yeniKatlar : KatSayilari;
        variable yeniYol    : KatSayilari;
        variable katToplami : integer range 0 to TOPLAM_KAPASITE;
        variable hataVar    : std_logic;
    begin
        if rising_edge(clk) then
            if rst = '1' then
                toplam      <= 0;
                katlar      <= (others => 0);
                yoldaki     <= (others => 0);
                sayimHatasi <= '0';
            else
                yeniToplam := toplam;
                yeniKatlar := katlar;
                yeniYol    := yoldaki;
                katToplami := 0;
                hataVar    := '0';

                if girisTamam = '1' then
                    if yeniToplam < TOPLAM_KAPASITE then
                        yeniToplam := yeniToplam + 1;
                        if yeniYol(atananKat) < KAT_KAPASITESI then
                            yeniYol(atananKat) := yeniYol(atananKat) + 1;
                        end if;
                    else
                        hataVar := '1';
                    end if;
                end if;

                if cikisTamam = '1' then
                    if yeniToplam > 0 then
                        yeniToplam := yeniToplam - 1;
                    else
                        hataVar := '1';
                    end if;
                end if;

                for i in 0 to KAT_SAYISI - 1 loop
                    if kataGiris(i) = '1' then
                        if yeniKatlar(i) < KAT_KAPASITESI then
                            yeniKatlar(i) := yeniKatlar(i) + 1;
                        else
                            hataVar := '1';
                        end if;
                        if yeniYol(i) > 0 then
                            yeniYol(i) := yeniYol(i) - 1;
                        end if;
                    end if;
                    if kattanCikis(i) = '1' then
                        if yeniKatlar(i) > 0 then
                            yeniKatlar(i) := yeniKatlar(i) - 1;
                        else
                            hataVar := '1';
                        end if;
                    end if;
                    katToplami := katToplami + yeniKatlar(i);
                end loop;

                if katToplami > yeniToplam then
                    hataVar := '1';
                end if;

                -- Yolda arac kalmadiysa yonlendirme sayilari temizlenir (surucu baska kata gitmis olabilir).
                if katToplami = yeniToplam then
                    yeniYol := (others => 0);
                end if;

                toplam      <= yeniToplam;
                katlar      <= yeniKatlar;
                yoldaki     <= yeniYol;
                sayimHatasi <= hataVar;
            end if;
        end if;
    end process;

    toplamArac     <= toplam;
    izlenenKatArac <= katlar(izlenenKat);
    enBosKat       <= enBosKatiBul(katlar, yoldaki);

end architecture davranis;

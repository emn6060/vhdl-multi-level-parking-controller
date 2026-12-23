library ieee;
use ieee.std_logic_1164.all;

-- Cok katli otopark kontrol sisteminin ust modulu: alt modulleri baglar, kat hatalarini birlestirir ve cikislari verir.
entity otoparkKontrol is
    generic (
        KAT_SAYISI     : positive := 3;
        KAT_KAPASITESI : positive := 10;
        TIK_BOLEN      : positive := 10000000;
        KAPANMA_SURESI : positive := 30;
        ZAMAN_ASIMI    : positive := 300
    );
    port (
        clk, rst                   : in  std_logic;
        girisA, girisB             : in  std_logic;
        cikisA, cikisB             : in  std_logic;
        katA, katB                 : in  std_logic_vector(KAT_SAYISI - 1 downto 0);
        acil, alarmSil             : in  std_logic;
        izlenenKat                 : in  integer range 0 to KAT_SAYISI - 1;
        girisBariyer, cikisBariyer : out std_logic;
        kirmiziIsik, atamaGecerli  : out std_logic;
        atananKat                  : out integer range 0 to KAT_SAYISI - 1;
        toplamArac                 : out integer range 0 to KAT_SAYISI * KAT_KAPASITESI;
        izlenenKatArac             : out integer range 0 to KAT_KAPASITESI;
        dolulukYuzdesi             : out integer range 0 to 100;
        dolulukSeviyesi            : out std_logic_vector(1 downto 0);
        doluLed, alarm             : out std_logic;
        alarmKodu                  : out std_logic_vector(3 downto 0)
    );
end entity otoparkKontrol;

architecture yapisal of otoparkKontrol is

    constant TOPLAM_KAPASITE : positive := KAT_SAYISI * KAT_KAPASITESI;
    constant HATA_YOK        : std_logic_vector(KAT_SAYISI - 1 downto 0) := (others => '0');

    component tikUretici is
        generic (TIK_BOLEN : positive);
        port (
            clk, rst : in  std_logic;
            tik      : out std_logic
        );
    end component;

    component girisFsm is
        generic (KAT_SAYISI, KAPANMA_SURESI, ZAMAN_ASIMI : positive);
        port (
            clk, rst, tik        : in  std_logic;
            sensorA, sensorB     : in  std_logic;
            acil, dolu           : in  std_logic;
            enBosKat             : in  integer range 0 to KAT_SAYISI - 1;
            bariyer, kirmiziIsik : out std_logic;
            atananKat            : out integer range 0 to KAT_SAYISI - 1;
            atamaGecerli         : out std_logic;
            gecisTamam, hata     : out std_logic
        );
    end component;

    component cikisFsm is
        generic (KAPANMA_SURESI, ZAMAN_ASIMI : positive);
        port (
            clk, rst, tik             : in  std_logic;
            sensorA, sensorB, acil    : in  std_logic;
            bariyer, gecisTamam, hata : out std_logic
        );
    end component;

    component katGecisFsm is
        generic (ZAMAN_ASIMI : positive);
        port (
            clk, rst, tik                : in  std_logic;
            sensorA, sensorB             : in  std_logic;
            kataGiris, kattanCikis, hata : out std_logic
        );
    end component;

    component aracSayaci is
        generic (KAT_SAYISI, KAT_KAPASITESI : positive);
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
    end component;

    component dolulukHesap is
        generic (TOPLAM_KAPASITE : positive);
        port (
            toplamArac      : in  integer range 0 to TOPLAM_KAPASITE;
            dolulukYuzdesi  : out integer range 0 to 100;
            dolulukSeviyesi : out std_logic_vector(1 downto 0);
            dolu            : out std_logic
        );
    end component;

    component alarmBirimi is
        port (
            clk, rst, alarmSil   : in  std_logic;
            girisHata, cikisHata : in  std_logic;
            katHata, sayimHatasi : in  std_logic;
            alarm                : out std_logic;
            alarmKodu            : out std_logic_vector(3 downto 0)
        );
    end component;

    signal tik, dolu                           : std_logic;
    signal girisTamam, cikisTamam              : std_logic;
    signal girisHata, cikisHata, katHata       : std_logic;
    signal sayimHatasi                         : std_logic;
    signal kataGiris, kattanCikis, katHatalari : std_logic_vector(KAT_SAYISI - 1 downto 0);
    signal enBosKat, atananKatIc               : integer range 0 to KAT_SAYISI - 1;
    signal toplamAracIc                        : integer range 0 to TOPLAM_KAPASITE;

begin

    zamanlayici : tikUretici
        generic map (TIK_BOLEN => TIK_BOLEN)
        port map (
            clk => clk, rst => rst, tik => tik
        );

    girisKapisi : girisFsm
        generic map (KAT_SAYISI => KAT_SAYISI, KAPANMA_SURESI => KAPANMA_SURESI, ZAMAN_ASIMI => ZAMAN_ASIMI)
        port map (
            clk => clk, rst => rst, tik => tik,
            sensorA => girisA, sensorB => girisB,
            acil => acil, dolu => dolu, enBosKat => enBosKat,
            bariyer => girisBariyer, kirmiziIsik => kirmiziIsik,
            atananKat => atananKatIc, atamaGecerli => atamaGecerli,
            gecisTamam => girisTamam, hata => girisHata
        );

    cikisKapisi : cikisFsm
        generic map (KAPANMA_SURESI => KAPANMA_SURESI, ZAMAN_ASIMI => ZAMAN_ASIMI)
        port map (
            clk => clk, rst => rst, tik => tik,
            sensorA => cikisA, sensorB => cikisB, acil => acil,
            bariyer => cikisBariyer, gecisTamam => cikisTamam, hata => cikisHata
        );

    katRampalari : for i in 0 to KAT_SAYISI - 1 generate
        rampa : katGecisFsm
            generic map (ZAMAN_ASIMI => ZAMAN_ASIMI)
            port map (
                clk => clk, rst => rst, tik => tik,
                sensorA => katA(i), sensorB => katB(i),
                kataGiris => kataGiris(i), kattanCikis => kattanCikis(i), hata => katHatalari(i)
            );
    end generate;

    sayac : aracSayaci
        generic map (KAT_SAYISI => KAT_SAYISI, KAT_KAPASITESI => KAT_KAPASITESI)
        port map (
            clk => clk, rst => rst,
            girisTamam => girisTamam, cikisTamam => cikisTamam,
            atananKat => atananKatIc, izlenenKat => izlenenKat,
            kataGiris => kataGiris, kattanCikis => kattanCikis,
            toplamArac => toplamAracIc, izlenenKatArac => izlenenKatArac,
            enBosKat => enBosKat, sayimHatasi => sayimHatasi
        );

    doluluk : dolulukHesap
        generic map (TOPLAM_KAPASITE => TOPLAM_KAPASITE)
        port map (
            toplamArac => toplamAracIc, dolulukYuzdesi => dolulukYuzdesi,
            dolulukSeviyesi => dolulukSeviyesi, dolu => dolu
        );

    alarmlar : alarmBirimi
        port map (
            clk => clk, rst => rst, alarmSil => alarmSil,
            girisHata => girisHata, cikisHata => cikisHata,
            katHata => katHata, sayimHatasi => sayimHatasi,
            alarm => alarm, alarmKodu => alarmKodu
        );

    katHata    <= '0' when katHatalari = HATA_YOK else '1';
    atananKat  <= atananKatIc;
    toplamArac <= toplamAracIc;
    doluLed    <= dolu;

end architecture yapisal;
